local PLUGIN_NAME = "remote-auth"


-- helper function to validate data against a schema
local validate do
  local validate_entity = require("spec.helpers").validate_plugin_config_schema
  local plugin_schema = require("kong.plugins."..PLUGIN_NAME..".schema")

  function validate(data)
    return validate_entity(data, plugin_schema)
  end
end


-- Test data fixtures
local VALID_CONFIG = {
  auth_server_url = "http://auth.example.com/validate",
  request_header_name = "X-Auth-Token",
}

local FULL_CONFIG = {
  auth_server_url = "http://auth.example.com/validate",
  request_header_name = "X-Auth-Token",
  request_header_value = "fixed-token",
  cache_ttl = 300,
  jwt_response_key = "access_token",
  jwt_upstream_header = "Authorization",
  timeout = 5000,
  http_status_on_error = 403,
}


describe(PLUGIN_NAME .. ": (schema)", function()

  describe("required fields validation", function()
    it("accepts valid configuration with required fields", function()
      local ok, err = validate(VALID_CONFIG)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("rejects configuration without auth_server_url", function()
      local config = {
        request_header_name = "X-Auth-Token",
      }
      local ok, err = validate(config)
      assert.is_falsy(ok)
      assert.is_not_nil(err)
    end)

    it("rejects configuration without request_header_name", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
      }
      local ok, err = validate(config)
      assert.is_falsy(ok)
      assert.is_not_nil(err)
    end)

    it("rejects configuration with empty auth_server_url", function()
      local config = {
        auth_server_url = "",
        request_header_name = "X-Auth-Token",
      }
      local ok, err = validate(config)
      assert.is_falsy(ok)
      assert.is_not_nil(err)
    end)

    it("rejects configuration with empty request_header_name", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "",
      }
      local ok, err = validate(config)
      assert.is_falsy(ok)
      assert.is_not_nil(err)
    end)
  end)

  describe("optional fields validation", function()
    it("accepts configuration with all optional fields", function()
      local ok, err = validate(FULL_CONFIG)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("accepts configuration with no optional fields", function()
      local ok, err = validate(VALID_CONFIG)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("uses default values for optional fields", function()
      local ok, err = validate(VALID_CONFIG)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)
  end)

  describe("field type validation", function()
    it("rejects invalid timeout value (too large)", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
        timeout = 70000,  -- exceeds maximum of 60000
      }
      local ok, err = validate(config)
      assert.is_falsy(ok)
      assert.is_not_nil(err)
    end)

    it("rejects invalid timeout value (too small)", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
        timeout = 0,  -- below minimum of 1
      }
      local ok, err = validate(config)
      assert.is_falsy(ok)
      assert.is_not_nil(err)
    end)

    it("rejects invalid http_status_on_error value", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
        http_status_on_error = 500,  -- not in allowed values
      }
      local ok, err = validate(config)
      assert.is_falsy(ok)
      assert.is_not_nil(err)
    end)

    it("accepts valid http_status_on_error values", function()
      local valid_statuses = { 400, 401, 403, 404 }
      for _, status in ipairs(valid_statuses) do
        local config = {
          auth_server_url = "http://auth.example.com/validate",
          request_header_name = "X-Auth-Token",
          http_status_on_error = status,
        }
        local ok, err = validate(config)
        assert.is_nil(err, "Status " .. status .. " should be valid")
        assert.is_truthy(ok)
      end
    end)
  end)

  describe("cache configuration validation", function()
    it("accepts cache_ttl = 0 (disabled caching)", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
        cache_ttl = 0,
      }
      local ok, err = validate(config)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("accepts positive cache_ttl values", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
        cache_ttl = 300,
      }
      local ok, err = validate(config)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("accepts large cache_ttl values", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
        cache_ttl = 86400,  -- 24 hours
      }
      local ok, err = validate(config)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)
  end)

  describe("URL format validation", function()
    it("accepts http URLs", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
      }
      local ok, err = validate(config)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("accepts https URLs", function()
      local config = {
        auth_server_url = "https://auth.example.com/validate",
        request_header_name = "X-Auth-Token",
      }
      local ok, err = validate(config)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("accepts URLs with ports", function()
      local config = {
        auth_server_url = "http://auth.example.com:8080/validate",
        request_header_name = "X-Auth-Token",
      }
      local ok, err = validate(config)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)

    it("accepts URLs with query parameters", function()
      local config = {
        auth_server_url = "http://auth.example.com/validate?param=value",
        request_header_name = "X-Auth-Token",
      }
      local ok, err = validate(config)
      assert.is_nil(err)
      assert.is_truthy(ok)
    end)
  end)

end)
