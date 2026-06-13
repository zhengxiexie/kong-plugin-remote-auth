local typedefs = require "kong.db.schema.typedefs"


local PLUGIN_NAME = "remote-auth"


local schema = {
  name = PLUGIN_NAME,
  fields = {
    { consumer = typedefs.no_consumer },  -- this plugin cannot be configured on a consumer (typical for auth plugins)
    { protocols = typedefs.protocols_http },
    { config = {
        type = "record",
        fields = {
          -- Required configuration
          { auth_server_url = {
              type = "string",
              required = true,
              description = "Remote authentication server URL (must start with http:// or https://)",
          }},
          { request_header_name = {
              type = "string",
              required = true,
              description = "HTTP header name to extract from incoming request (e.g., X-Auth-Token)",
          }},
          
          -- Optional configuration for enhanced features
          { request_header_value = {
              type = "string",
              required = false,
              description = "Fixed header value to use instead of extracting from request (overrides extracted value)",
          }},
          { cache_ttl = {
              type = "number",
              default = 0,
              description = "Cache time-to-live in seconds (0 = disabled, recommended: 60-3600)",
          }},
          { jwt_response_key = {
              type = "string",
              required = false,
              description = "JSON key path to extract JWT token from auth server response (e.g., 'access_token' or 'data.token')",
          }},
          { jwt_upstream_header = {
              type = "string",
              default = "Authorization",
              description = "HTTP header name to forward JWT token to upstream service",
          }},
          { timeout = {
              type = "number",
              default = 10000,
              between = { 1, 60000 },
              description = "HTTP request timeout in milliseconds (1-60000, recommended: 5000-10000)",
          }},
          { http_status_on_error = {
              type = "number",
              default = 401,
              one_of = { 400, 401, 403, 404 },
              description = "HTTP status code to return on authentication failure (400=Bad Request, 401=Unauthorized, 403=Forbidden, 404=Not Found)",
          }},
        },
      },
    },
  },
}

return schema
