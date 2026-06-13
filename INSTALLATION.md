# Installation Guide for Kong Remote Auth Plugin

## Prerequisites

- Kong Gateway 3.4+
- LuaRocks (for installation)
- Docker and Docker Compose (for testing with Pongo)

## Installation Methods

### Method 1: Using LuaRocks (Production)

```bash
# Build the rock
luarocks make kong-plugin-remote-auth-1.0.0-1.rockspec

# Install the plugin
luarocks install kong-plugin-remote-auth-1.0.0-1.rockspec

# Add to Kong configuration
# Edit kong.conf and add:
# plugins = bundled,remote-auth
```

### Method 2: Manual Installation

```bash
# Copy plugin files to Kong's plugins directory
sudo cp -r kong/plugins/remote-auth /usr/local/kong/plugins/

# Update Kong configuration to load the plugin
# Edit kong.conf and add:
# plugins = bundled,remote-auth

# Restart Kong
sudo kong restart
```

## Verification

After installation, verify the plugin is loaded:

```bash
curl http://localhost:8001/plugins
```

You should see `remote-auth` in the list of available plugins.

## Configuration Examples

### Basic Usage

```bash
# Create a service
curl -X POST http://localhost:8001/services \
  -d "name=my-service" \
  -d "url=http://httpbin.org"

# Create a route
curl -X POST http://localhost:8001/services/my-service/routes \
  -d "paths[]=/api"

# Enable the plugin
curl -X POST http://localhost:8001/services/my-service/plugins \
  -d "name=remote-auth" \
  -d "config.auth_server_url=http://auth.example.com/validate" \
  -d "config.request_header_name=X-Auth-Token"
```

### With Caching and JWT

```bash
curl -X POST http://localhost:8001/services/my-service/plugins \
  -d "name=remote-auth" \
  -d "config.auth_server_url=http://auth.example.com/validate" \
  -d "config.request_header_name=X-Auth-Token" \
  -d "config.cache_ttl=300" \
  -d "config.jwt_response_key=access_token" \
  -d "config.jwt_upstream_header=Authorization"
```

## Testing

### Using Pongo (Development)

```bash
# Install Pongo
git clone https://github.com/Kong/kong-pongo.git
ln -s $(realpath kong-pongo/pongo.sh) ~/.local/bin/pongo

# Run tests
pongo run

# Run linting
pongo lint
```