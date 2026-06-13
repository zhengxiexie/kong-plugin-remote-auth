# Security Policy

## Supported Versions

Currently, only the latest version of the Kong Remote Auth Plugin is supported.

| Version | Supported |
|---------|-----------|
| 1.0.0   | Yes       |

## Reporting a Vulnerability

If you discover a security vulnerability, please report it responsibly.

### How to Report

1. **Do not** create a public issue
2. Send an email to: security@example.com
3. Include:
   - Description of the vulnerability
   - Steps to reproduce
   - Potential impact
   - Suggested fix (if known)

### Response Time

- Initial response within 48 hours
- Detailed analysis within 7 days
- Patch release as soon as feasible

### Disclosure Policy

- We will coordinate disclosure with you
- Public disclosure will occur after a fix is released
- Credit will be given for responsible disclosure

## Security Best Practices

### For Users

1. **Use HTTPS**: Always use HTTPS for auth server URLs in production
2. **Secure Headers**: Ensure authentication headers are not logged
3. **Cache Security**: Be aware that cached auth results may be stale
4. **Rate Limiting**: Implement rate limiting on the auth server
5. **Token Validation**: Validate token format and length before forwarding
6. **Network Security**: Use VPNs or private networks for auth server communication

### For Developers

1. **Input Validation**: Always validate and sanitize input
2. **Error Handling**: Don't expose sensitive information in error messages
3. **Logging**: Avoid logging sensitive data (tokens, credentials)
4. **Dependencies**: Keep dependencies up to date
5. **Code Review**: All code changes should undergo security review

## Known Security Considerations

### Caching

- Cached authentication results may become stale
- Consider cache TTL carefully based on your security requirements
- Implement cache invalidation if needed

### Token Exposure

- Tokens are forwarded to upstream services
- Ensure upstream services handle tokens securely
- Consider token encryption if needed

### Network Communication

- Plugin communicates with external auth server
- Ensure network communication is secure
- Consider mutual TLS if additional security is needed

## Security Updates

Security updates will be announced via:
- GitHub Security Advisories
- Release notes in CHANGELOG.md
- Email notifications for critical updates

## Additional Resources

- [Kong Security Best Practices](https://docs.konghq.com/gateway/latest/security/)
- [OWASP API Security Top 10](https://owasp.org/www-project-api-security/)
- [CWE/SANS Top 25](https://cwe.mitre.org/top25/)