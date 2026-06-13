# Contributing to Kong Remote Auth Plugin

Thank you for your interest in contributing to the Kong Remote Auth Plugin! This document provides guidelines for contributing.

## Code of Conduct

- Be respectful and inclusive
- Provide constructive feedback
- Focus on what is best for the community
- Show empathy towards other community members

## Development Setup

### Prerequisites

- Kong Gateway 3.4+
- LuaRocks
- Docker and Docker Compose (for testing with Pongo)
- Lua development environment

### Setting Up Development Environment

```bash
# Clone the repository
git clone https://github.com/yourusername/kong-plugin-remote-auth.git
cd kong-plugin-remote-auth

# Install dependencies
luarocks install --only-deps --tree ./kong/plugins/remote-auth kong-plugin-remote-auth-1.0.0-1.rockspec

# Run tests
pongo run
```

## Development Workflow

1. **Fork the repository** and create your branch from `main`
2. **Make your changes** following the coding standards
3. **Write tests** for new functionality
4. **Run tests** to ensure everything passes
5. **Update documentation** if needed
6. **Submit a pull request** with a clear description

## Coding Standards

### Lua Style Guide

- Use 2 spaces for indentation
- Use snake_case for variable and function names
- Use PascalCase for modules and classes
- Add comments for complex logic
- Follow existing code style

### Documentation

- Add function documentation using LuaDoc format
- Update README.md for user-facing changes
- Update CHANGELOG.md for notable changes

### Testing

- Write unit tests for pure functions
- Write integration tests for HTTP interactions
- Ensure all tests pass before submitting
- Aim for high test coverage

## Testing

### Running Tests

```bash
# Run all tests
pongo run

# Run specific test file
pongo run spec/remote-auth/01-schema_spec.lua

# Run with verbose output
pongo run --verbose
```

### Test Structure

- `spec/remote-auth/01-schema_spec.lua` - Schema validation tests
- `spec/remote-auth/02-unit_spec.lua` - Unit tests for core logic
- `spec/remote-auth/10-integration_spec.lua` - Integration tests

## Pull Request Guidelines

### PR Description

- Describe the changes made
- Explain the motivation for the changes
- List any breaking changes
- Reference related issues

### PR Checklist

- [ ] Code follows project style guidelines
- [ ] Tests added/updated for new functionality
- [ ] All tests pass
- [ ] Documentation updated
- [ ] CHANGELOG.md updated
- [ ] Commit messages are clear

## Commit Message Guidelines

Follow conventional commits format:

```
<type>(<scope>): <subject>

<body>

<footer>
```

Types: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`

Example:
```
feat(auth): add support for custom authentication headers

Add configuration option to specify custom authentication
headers that should be forwarded to the auth server.

Closes #123
```

## Issue Reporting

### Bug Reports

- Use the bug report template
- Provide steps to reproduce
- Include environment details (Kong version, OS, etc.)
- Attach relevant logs

### Feature Requests

- Describe the feature clearly
- Explain the use case
- Consider if it fits the project scope
- Provide implementation suggestions if possible

## Questions

For questions about usage or development:
- Open a GitHub issue with the `question` label
- Check existing issues first
- Provide context and details

## License

By contributing, you agree that your contributions will be licensed under the MIT License.