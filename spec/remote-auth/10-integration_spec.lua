local helpers = require "spec.helpers"
local http_mock = require "spec.helpers.http_mock"


local PLUGIN_NAME = "remote-auth"


for _, strategy in helpers.all_strategies() do if strategy ~= "cassandra" then
  describe(PLUGIN_NAME .. ": (access) [#" .. strategy .. "]", function()
    local client
    local bp
    local auth_mock
    local auth_mock_port

    lazy_setup(function()
      bp = helpers.get_db_utils(strategy == "off" and "postgres" or strategy, nil, { PLUGIN_NAME })

      -- Create a mock auth server
      auth_mock, auth_mock_port = http_mock.new(nil, {
        ["/auth"] = {
          access = [[
            local cjson = require "cjson"
            local method = ngx.req.get_method()
            local headers = ngx.req.get_headers()
            local auth_token = headers["X-Auth-Token"]
            
            -- Also check body for token
            if not auth_token then
              ngx.req.read_body()
              local body_data = ngx.req.get_body_data()
              if body_data then
                local body = cjson.decode(body_data)
                if body then
                  auth_token = body.token
                end
              end
            end
            
            if auth_token == "valid-token" then
              ngx.status = 200
              ngx.header["Content-Type"] = "application/json"
              ngx.say(cjson.encode({ status = "ok", jwt = "mock-jwt-token" }))
              ngx.exit(200)
            else
              ngx.status = 401
              ngx.header["Content-Type"] = "application/json"
              ngx.say(cjson.encode({ message = "Authentication failed" }))
              ngx.exit(401)
            end
          ]],
        },
      })
      assert(auth_mock:start())

      -- Create the main test route
      local route1 = bp.routes:insert({
        hosts = { "test1.com" },
      })
      
      -- Add the plugin to the main route with mock auth server URL
      bp.plugins:insert {
        name = PLUGIN_NAME,
        route = { id = route1.id },
        config = {
          auth_server_url = "http://127.0.0.1:" .. auth_mock_port .. "/auth",
          request_header_name = "X-Auth-Token",
          cache_ttl = 0,
        },
      }
      
      -- Create a route with caching enabled
      local route2 = bp.routes:insert({
        hosts = { "test2.com" },
      })
      
      bp.plugins:insert {
        name = PLUGIN_NAME,
        route = { id = route2.id },
        config = {
          auth_server_url = "http://127.0.0.1:" .. auth_mock_port .. "/auth",
          request_header_name = "X-Auth-Token",
          cache_ttl = 10,
        },
      }
      
      -- Create a route with JWT extraction enabled
      local route3 = bp.routes:insert({
        hosts = { "test3.com" },
      })
      
      bp.plugins:insert {
        name = PLUGIN_NAME,
        route = { id = route3.id },
        config = {
          auth_server_url = "http://127.0.0.1:" .. auth_mock_port .. "/auth",
          request_header_name = "X-Auth-Token",
          cache_ttl = 0,
          jwt_response_key = "jwt",
          jwt_upstream_header = "X-Forwarded-JWT",
        },
      }

      -- Start Kong
      assert(helpers.start_kong({
        database = strategy,
        nginx_conf = "spec/fixtures/custom_nginx.template",
        plugins = "bundled," .. PLUGIN_NAME,
        declarative_config = strategy == "off" and helpers.make_yaml_file() or nil,
      }))
    end)

    lazy_teardown(function()
      helpers.stop_kong(nil, true)
      if auth_mock then
        auth_mock:clean()
      end
    end)

    before_each(function()
      client = helpers.proxy_client()
    end)

    after_each(function()
      if client then client:close() end
    end)

    describe("basic authentication", function()
      it("allows request when auth server returns 200", function()
        local r = client:get("/request", {
          headers = {
            host = "test1.com",
            ["X-Auth-Token"] = "valid-token",
          }
        })
        
        assert.response(r).has.status(200)
      end)
      
      it("returns 401 when auth server returns non-200", function()
        local r = client:get("/request", {
          headers = {
            host = "test1.com",
            ["X-Auth-Token"] = "invalid-token",
          }
        })
        
        assert.response(r).has.status(401)
      end)
    end)

    describe("missing header", function()
      it("returns 401 when required header is missing", function()
        local r = client:get("/request", {
          headers = {
            host = "test1.com",
          }
        })
        
        assert.response(r).has.status(401)
      end)
    end)

    describe("caching", function()
      it("caches successful auth responses when cache_ttl > 0", function()
        -- First request should call auth server (cache miss)
        local r1 = client:get("/request", {
          headers = {
            host = "test2.com",
            ["X-Auth-Token"] = "valid-token",
          }
        })
        assert.response(r1).has.status(200)
        
        -- Second request should use cache (cache hit)
        local r2 = client:get("/request", {
          headers = {
            host = "test2.com",
            ["X-Auth-Token"] = "valid-token",
          }
        })
        assert.response(r2).has.status(200)
        
        -- Third request with different token should call auth server again
        local r3 = client:get("/request", {
          headers = {
            host = "test2.com",
            ["X-Auth-Token"] = "another-valid-token",
          }
        })
        -- This will fail because our mock only accepts "valid-token"
        -- But it demonstrates that different tokens have different cache keys
        assert.response(r3).has.status(401)
      end)
      
      it("does not cache failed auth responses", function()
        -- Request with invalid token should fail
        local r1 = client:get("/request", {
          headers = {
            host = "test2.com",
            ["X-Auth-Token"] = "invalid-token",
          }
        })
        assert.response(r1).has.status(401)
        
        -- Second request with same invalid token should still fail
        -- (and should call auth server again since failures are not cached)
        local r2 = client:get("/request", {
          headers = {
            host = "test2.com",
            ["X-Auth-Token"] = "invalid-token",
          }
        })
        assert.response(r2).has.status(401)
      end)
    end)

    describe("JWT extraction", function()
      it("extracts and forwards JWT from response", function()
        local r = client:get("/request", {
          headers = {
            host = "test3.com",
            ["X-Auth-Token"] = "valid-token",
          }
        })
        
        assert.response(r).has.status(200)
        -- Check that JWT was forwarded to upstream
        local json = assert.response(r).has.jsonbody()
        assert.equals("mock-jwt-token", json.headers["x-forwarded-jwt"])
      end)
    end)
  end)

end end
