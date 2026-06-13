local PLUGIN_NAME = "remote-auth"


describe(PLUGIN_NAME .. ": (unit)", function()

  local plugin, config
  local mock_kong
  local captured_headers = {}
  local captured_response = {}
  local captured_cache = {}

  -- Test configuration fixture
  local BASE_CONFIG = {
    auth_server_url = "http://auth.example.com/validate",
    request_header_name = "X-Auth-Token",
    cache_ttl = 0,
    timeout = 10000,
    http_status_on_error = 401,
  }

  setup(function()
    -- Mock Kong PDK functions
    mock_kong = {
      log = {
        debug = function() end,
        warn = function() end,
        err = function() end,
        inspect = function() end,
      },
      request = {
        get_header = function(name)
          return captured_headers[name]
        end,
      },
      service = {
        request = {
          set_header = function(name, val)
            captured_headers[name] = val
          end,
        },
      },
      response = {
        exit = function(status, body)
          captured_response.status = status
          captured_response.body = body
          error("kong.response.exit called")
        end,
      },
      cache = {
        get = function(key)
          return captured_cache[key]
        end,
        set = function(key, value, ttl)
          captured_cache[key] = value
          return true
        end,
      },
    }

    _G.kong = mock_kong

    -- Load the plugin code
    plugin = require("kong.plugins."..PLUGIN_NAME..".handler")
  end)

  before_each(function()
    -- Reset captured data
    captured_headers = {}
    captured_response = {}
    captured_cache = {}
    config = {
      auth_server_url = BASE_CONFIG.auth_server_url,
      request_header_name = BASE_CONFIG.request_header_name,
      cache_ttl = BASE_CONFIG.cache_ttl,
      timeout = BASE_CONFIG.timeout,
      http_status_on_error = BASE_CONFIG.http_status_on_error,
    }
  end)

  describe("access handler", function()
    describe("header validation", function()
      it("returns 401 when required header is missing", function()
        assert.has_error(function()
          plugin:access(config)
        end, "kong.response.exit called")
        assert.equal(401, captured_response.status)
        assert.equal("Missing required authentication header: X-Auth-Token", captured_response.body.message)
      end)

      it("returns 401 when required header is empty string", function()
        captured_headers["X-Auth-Token"] = ""
        
        assert.has_error(function()
          plugin:access(config)
        end, "kong.response.exit called")
        assert.equal(401, captured_response.status)
      end)

      it("returns 401 when required header is only whitespace", function()
        captured_headers["X-Auth-Token"] = "   "
        
        assert.has_error(function()
          plugin:access(config)
        end, "kong.response.exit called")
        assert.equal(401, captured_response.status)
      end)
    end)
  end)

end)
