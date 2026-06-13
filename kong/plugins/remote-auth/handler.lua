-- Remote Auth Plugin for Kong Gateway
-- This plugin authenticates requests by forwarding a header to a remote auth server
-- and caching the results for improved performance.

-- @module kong.plugins.remote-auth.handler
-- @author Kong Plugin Development Team
-- @license MIT
-- @version 1.0.0

local http = require "resty.http"
local cjson = require "cjson.safe"

-- Constants
local CACHE_KEY_PREFIX = "remote-auth"

local ERROR_MESSAGES = {
  MISSING_HEADER = "Missing required authentication header",
  AUTH_FAILED = "Authentication failed",
  AUTH_UNAVAILABLE = "Authentication service unavailable",
  INVALID_CONFIG = "Invalid plugin configuration",
}

local HTTP_STATUS = {
  OK = 200,
  BAD_REQUEST = 400,
  UNAUTHORIZED = 401,
  FORBIDDEN = 403,
  NOT_FOUND = 404,
  SERVICE_UNAVAILABLE = 503,
}

local RemoteAuthHandler = {
  VERSION = "1.0.0",
  PRIORITY = 1000,  -- Same priority as Key Auth plugin
}

local kong = kong


-- Generate a cache key for authentication results
-- Uses a simple format; for production with sensitive data, consider hashing
-- @param conf table Plugin configuration
-- @param header_value string The header value to authenticate
-- @return string Cache key
local function get_cache_key(conf, header_value)
  return string.format("%s:%s:%s", CACHE_KEY_PREFIX, conf.auth_server_url, header_value)
end


-- Validate and sanitize header value
-- @param header_value string|nil The header value to validate
-- @return string|nil Sanitized header value or nil if invalid
local function validate_header_value(header_value)
  if not header_value or type(header_value) ~= "string" then
    return nil
  end
  
  -- Trim whitespace
  local trimmed = string.gsub(header_value, "^%s*(.-)%s*$", "%1")
  
  -- Check if empty after trimming
  if trimmed == "" then
    return nil
  end
  
  return trimmed
end


-- Extract JWT from auth server response with error handling
-- @param response_body string Response body from auth server
-- @param jwt_key string|nil JSON key to extract JWT from
-- @return string|nil JWT token or nil if extraction fails
local function extract_jwt_from_response(response_body, jwt_key)
  if not jwt_key or not response_body or type(response_body) ~= "string" then
    return nil
  end
  
  local body, decode_err = cjson.decode(response_body)
  if not body then
    kong.log.warn("Failed to decode JWT response: ", decode_err)
    return nil
  end
  
  if type(body) ~= "table" then
    kong.log.warn("JWT response is not a table/object")
    return nil
  end
  
  local jwt = body[jwt_key]
  if not jwt or type(jwt) ~= "string" then
    kong.log.debug("JWT not found or invalid type in response")
    return nil
  end
  
  return jwt
end


-- Make HTTP request to the authentication server with proper resource management
-- @param conf table Plugin configuration
-- @param header_value string The header value to authenticate
-- @return table|nil HTTP response or nil on error
-- @return string|nil Error message or nil on success
local function call_auth_server(conf, header_value)
  local httpc = http.new()
  if not httpc then
    kong.log.err("Failed to create HTTP client")
    return nil, ERROR_MESSAGES.AUTH_UNAVAILABLE
  end
  
  -- Set timeout
  httpc:set_timeout(conf.timeout)
  
  -- Prepare request body
  local request_body = cjson.encode({ token = header_value })
  if not request_body then
    kong.log.err("Failed to encode request body")
    return nil, ERROR_MESSAGES.INVALID_CONFIG
  end
  
  -- Make request
  local res, err = httpc:request_uri(conf.auth_server_url, {
    method = "POST",
    headers = {
      [conf.request_header_name] = header_value,
      ["Content-Type"] = "application/json",
      ["User-Agent"] = "Kong-Remote-Auth/1.0",
      ["Accept"] = "application/json",
    },
    body = request_body,
  })
  
  if not res then
    kong.log.err("Auth server request failed: ", err)
    return nil, err or ERROR_MESSAGES.AUTH_UNAVAILABLE
  end
  
  return res, nil
end


-- Perform authentication and return result for caching
-- @param conf table Plugin configuration
-- @param header_value string The header value to authenticate
-- @return table|nil Authentication result or nil on error
-- @return string|nil Error message or nil on success
local function authenticate_and_get_result(conf, header_value)
  local res, err = call_auth_server(conf, header_value)
  
  if not res then
    return nil, err
  end
  
  -- Check HTTP status
  if res.status ~= HTTP_STATUS.OK then
    kong.log.warn("Auth failed with status: ", res.status)
    return nil, ERROR_MESSAGES.AUTH_FAILED
  end
  
  -- Extract JWT if configured
  local jwt = nil
  if conf.jwt_response_key then
    jwt = extract_jwt_from_response(res.body, conf.jwt_response_key)
  end
  
  -- Return result to be cached
  return {
    status = res.status,
    jwt = jwt,
  }, nil
end


-- Handle authentication error and return appropriate response
-- @param err string Error message
-- @param conf table Plugin configuration
local function handle_auth_error(err, conf)
  if err == ERROR_MESSAGES.AUTH_FAILED then
    kong.log.warn("Authentication failed")
    return kong.response.exit(conf.http_status_on_error, {
      message = ERROR_MESSAGES.AUTH_FAILED
    })
  else
    kong.log.err("Auth server error: ", err)
    return kong.response.exit(HTTP_STATUS.SERVICE_UNAVAILABLE, {
      message = ERROR_MESSAGES.AUTH_UNAVAILABLE
    })
  end
end


-- Initialize worker (optional)
-- @param conf table Plugin configuration
function RemoteAuthHandler:init_worker(conf)
  kong.log.debug("Remote Auth plugin initialized, version: ", self.VERSION)
end


-- Main access phase handler
-- @param conf table Plugin configuration
function RemoteAuthHandler:access(conf)
  -- Step 1: Extract and validate the header value from the request
  local header_value = conf.request_header_value or 
                      kong.request.get_header(conf.request_header_name)
  
  local validated_value = validate_header_value(header_value)
  if not validated_value then
    kong.log.warn("Missing or invalid required header: ", conf.request_header_name)
    return kong.response.exit(conf.http_status_on_error, {
      message = string.format("%s: %s", ERROR_MESSAGES.MISSING_HEADER, conf.request_header_name)
    })
  end
  
  -- Step 2: Check cache if enabled
  local auth_result = nil
  
  if conf.cache_ttl > 0 then
    local cache_key = get_cache_key(conf, validated_value)
    kong.log.debug("Checking cache for key: ", cache_key)
    
    -- Use Kong's callback-based cache API
    auth_result = kong.cache:get(cache_key, { ttl = conf.cache_ttl }, function()
      kong.log.debug("Cache miss, calling auth server for: ", validated_value)
      
      local result, err = authenticate_and_get_result(conf, validated_value)
      if err then
        -- Return nil to indicate cache miss, error will be handled below
        kong.log.warn("Cache callback error: ", err)
        return nil
      end
      
      return result
    end)
    
    if auth_result then
      kong.log.debug("Cache hit for: ", validated_value)
    else
      kong.log.debug("Cache miss for: ", validated_value)
    end
  end
  
  -- Step 3: If cache miss or cache disabled, call auth server directly
  if not auth_result then
    kong.log.debug("Calling auth server directly for: ", validated_value)
    
    local result, err = authenticate_and_get_result(conf, validated_value)
    
    if err then
      return handle_auth_error(err, conf)
    end
    
    auth_result = result
  end
  
  -- Step 4: Forward JWT to upstream if configured and available
  if auth_result.jwt then
    kong.service.request.set_header(conf.jwt_upstream_header, auth_result.jwt)
    kong.log.debug("Forwarded JWT to upstream: ", conf.jwt_upstream_header)
  end
  
  -- Allow request to proceed to upstream
  kong.log.debug("Authentication successful for header value: ", validated_value)
end

return RemoteAuthHandler
