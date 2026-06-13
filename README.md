# Kong Remote Auth Plugin

A Kong Gateway authentication plugin that validates requests by forwarding headers to a remote authentication server.

## Overview

This plugin intercepts incoming requests, extracts a specified header, and forwards it to a remote authentication server for validation. If the authentication server returns a 200 OK status, the request is allowed to proceed to the upstream service. Otherwise, the client receives a configurable 40x error response.

## Features

- **Remote Authentication**: Forward request headers to a remote auth server for validation
- **Configurable Headers**: Specify which header to extract from incoming requests
- **Response Caching**: Optional caching of authentication results with configurable TTL
- **JWT Extraction**: Extract JWT tokens from auth server responses and forward them to upstream services
- **Flexible Error Handling**: Configurable HTTP status codes for authentication failures
- **Timeout Configuration**: Adjustable timeout for auth server requests
- **Input Validation**: Header value validation with whitespace trimming
- **Connection Pooling**: Efficient HTTP connection reuse

## Configuration

### Required Parameters

| Parameter | Type | Description |
|-----------|------|-------------|
| `auth_server_url` | string | URL of the remote authentication server (must start with http:// or https://) |
| `request_header_name` | string | Name of the header to extract from incoming requests (e.g., X-Auth-Token) |

### Optional Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `request_header_value` | string | nil | Fixed header value to use instead of extracting from request (overrides extracted value) |
| `cache_ttl` | number | 0 | Cache TTL in seconds (0 = disabled, recommended: 60-3600) |
| `jwt_response_key` | string | nil | JSON key to extract JWT from response (e.g., 'access_token' or 'data.token') |
| `jwt_upstream_header` | string | "Authorization" | Header name to forward JWT to upstream service |
| `timeout` | number | 10000 | Request timeout in milliseconds (1-60000, recommended: 5000-10000) |
| `http_status_on_error` | number | 401 | HTTP status code on auth failure (400, 401, 403, 404) |

## Usage Examples

### Basic Configuration

```bash
curl -X POST http://localhost:8001/routes/{route_id}/plugins \
  -d "name=remote-auth" \
  -d "config.auth_server_url=http://auth.example.com/validate" \
  -d "config.request_header_name=X-Auth-Token"
```

### With Caching Enabled

```bash
curl -X POST http://localhost:8001/routes/{route_id}/plugins \
  -d "name=remote-auth" \
  -d "config.auth_server_url=http://auth.example.com/validate" \
  -d "config.request_header_name=X-Auth-Token" \
  -d "config.cache_ttl=300"
```

### With JWT Extraction

```bash
curl -X POST http://localhost:8001/routes/{route_id}/plugins \
  -d "name=remote-auth" \
  -d "config.auth_server_url=http://auth.example.com/validate" \
  -d "config.request_header_name=X-Auth-Token" \
  -d "config.jwt_response_key=access_token" \
  -d "config.jwt_upstream_header=Authorization"
```

### Using Declarative Configuration (YAML)

```yaml
_format_version: "3.0"

services:
  - name: my-service
    url: http://upstream-service:8080
    routes:
      - name: my-route
        paths:
          - /api
        plugins:
          - name: remote-auth
            config:
              auth_server_url: http://auth.example.com/validate
              request_header_name: X-Auth-Token
              cache_ttl: 300
              jwt_response_key: access_token
              jwt_upstream_header: Authorization
              timeout: 5000
              http_status_on_error: 401
```

## Authentication Server Requirements

The authentication server must:
- Accept POST requests with JSON body: `{"token": "<header_value>"}`
- Return HTTP 200 with JSON body on successful authentication
- Return non-200 status on authentication failure
- Optionally include JWT token in response for extraction

### Example Auth Server Response

```json
{
  "status": "ok",
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
}
```

## Installation

### Using Pongo (Development)

```bash
# Clone the repository
git clone <repository-url>
cd kong-plugin-remote-auth

# Run tests
pongo run
```

### Using LuaRocks (Production)

```bash
# Build the rock
luarocks make kong-plugin-remote-auth-1.0.0-1.rockspec

# Install the plugin
luarocks install kong-plugin-remote-auth-1.0.0-1.rockspec

# Add to Kong configuration
# Edit kong.conf and add:
# plugins = bundled,remote-auth

# Restart Kong
kong restart
```

## Performance Considerations

- **Caching**: Enable caching with appropriate TTL to reduce auth server load
- **Timeout**: Set appropriate timeout to prevent hanging requests
- **Connection Pooling**: The plugin uses HTTP connection pooling automatically
- **Network Latency**: Consider network latency between Kong and auth server

## Security Considerations

- **HTTPS**: Use HTTPS for auth server URL in production
- **Header Security**: Ensure authentication headers are not logged
- **Cache Security**: Be aware that cached auth results may be stale
- **Rate Limiting**: Consider rate limiting on the auth server
- **Token Validation**: Validate token format and length before forwarding

## Troubleshooting

### Plugin returns 503 Service Unavailable
- Check auth server URL is correct and accessible
- Verify auth server is running and responding
- Check network connectivity between Kong and auth server
- Review Kong error logs for detailed error messages

### Plugin returns 401 Unauthorized
- Verify the request header is being sent correctly
- Check auth server logic for token validation
- Ensure header name configuration matches actual header name

### Caching not working
- Verify cache_ttl is set to a positive value
- Check Kong cache configuration
- Review debug logs for cache hit/miss information

### JWT not forwarded to upstream
- Verify jwt_response_key matches auth server response structure
- Check jwt_upstream_header configuration
- Ensure auth server returns JWT in expected format

## Testing

The plugin includes comprehensive tests:
- Schema validation tests
- Unit tests for core logic
- Integration tests with mock auth server

Run tests with:
```bash
pongo run
```

## License

MIT License - see LICENSE file for details

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.

## Support

For issues and questions, please open a GitHub issue.
# Run linting
pongo lint
```

### Production Installation

```bash
# Build the rock
luarocks make kong-plugin-remote-auth-1.0.0-1.rockspec

# Install
luarocks install kong-plugin-remote-auth-1.0.0-1.rockspec
```

## Usage Example

### Basic Configuration

```bash
curl -X POST http://localhost:8001/services/my-service/plugins \
  -d "name=remote-auth" \
  -d "config.auth_server_url=http://auth.example.com/validate" \
  -d "config.request_header_name=X-Auth-Token"
```

### With Caching and JWT Extraction

```bash
curl -X POST http://localhost:8001/services/my-service/plugins \
  -d "name=remote-auth" \
  -d "config.auth_server_url=http://auth.example.com/validate" \
  -d "config.request_header_name=X-Auth-Token" \
  -d "config.cache_ttl=300" \
  -d "config.jwt_response_key=access_token" \
  -d "config.jwt_upstream_header=Authorization"
```

## Authentication Server Expected Behavior

The authentication server should:
- Accept POST requests with the header value in the request body as JSON: `{"token": "<header-value>"}`
- Return `200 OK` for successful authentication
- Return any other status code for authentication failure
- Optionally return a JSON response with a JWT token if `jwt_response_key` is configured

### Example Auth Server Response

```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "expires_in": 3600
}
```

## Development

### Running Tests

```bash
# Run all tests
pongo run

# Run specific test file
pongo run spec/remote-auth/01-schema_spec.lua

# Run with coverage
pongo run -- --coverage
```

### Code Quality

```bash
# Run LuaCheck
pongo lint
```

## License

Apache 2.0
