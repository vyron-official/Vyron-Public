# Security policy

Vyron is beta software. Do not assume that its capability checks, native
extension boundary, JIT, or resource limits are a security boundary sufficient
for running hostile code without operating-system isolation.

## Reporting a vulnerability

Please use GitHub's **Report a vulnerability** feature in the repository's
Security tab when it is enabled. Do not publish exploit details in a public
issue before maintainers have had a reasonable opportunity to investigate.

Include the affected version, host operating system and architecture, build
configuration, reproduction steps, expected behavior, actual behavior, and any
relevant logs. Remove secrets and personal data from reports.

## Supported security expectations

- Run untrusted programs in an OS-level sandbox/container in addition to
  Vyron's own sandbox mode.
- Treat native extensions and FFI code as trusted native code.
- Keep the runtime and dependencies updated.
- Verify release checksums and provenance before installing binaries.
