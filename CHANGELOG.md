# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial release of Kong Remote Auth Plugin
- Remote authentication via HTTP header forwarding
- Configurable caching with TTL support
- JWT extraction and forwarding
- Input validation with whitespace trimming
- Comprehensive error handling
- Connection pooling for performance
- Schema validation
- Unit and integration tests

### Security
- Input validation for header values
- JSON parsing error handling
- Timeout configuration to prevent hanging requests

## [1.0.0] - 2024-01-01

### Added
- Initial release
- Core authentication functionality
- Cache support
- JWT extraction
- Configuration validation
- Test suite

[Unreleased]: https://github.com/yourusername/kong-plugin-remote-auth/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/yourusername/kong-plugin-remote-auth/releases/tag/v1.0.0