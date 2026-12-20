# Vyron roadmap — 0.9.9-beta.2

| Item | State |
|---|---|
| `sig` as the sole function declaration keyword (legacy spelling is an ordinary identifier) | Implemented; new spec case added |
| Direct class construction without `new` | Implemented and spec-tested |
| Interface default methods | Instance defaults and static helpers with bodies implemented; `super` dispatch from an interface default remains unsupported |
| User-defined sandbox accept/reject rules | Implemented; `--policy`, `--deny`, and `VYRON_DENY` tested |
| Shell editor | PTY smoke passes; mouse selection and multi-cursor editing remain unsupported |
| KyronJIT ASan+UBSan loop-carried-register finding | Not reproduced in current standalone sanitizer tests |
| KyronJIT ThreadSanitizer test | Standalone CTest 2/2 passes on Linux x86-64 |
| Full Vyron ASan/UBSan test | Pending; compiler process was killed in this container at both 8 and 2 jobs |
| Full Vyron ThreadSanitizer test | Pending |
| Annotation processing | Source templates, custom annotation templates and AST runtime hooks implemented; arbitrary user-defined transformation of literal-string contents remains unsupported |
| Real-hardware validation (Android/Termux, macOS, Windows x86-64/ARM64) | Pending native CI/device execution |
| Third-party native bundle provenance (`std/native/aarch64/`) | Open; binaries are excluded from public output |
| Independent sandbox/security review | Not performed; requires a qualified external reviewer |

The 2026-12-20 Linux x86-64 results are recorded in `TEST_RESULTS_0.9.9-beta.2.md`. Continue with full-VM sanitizer runs, native platform tests, licence/provenance review and an external security review.

| Default trust mode | Changed to deny-by-default; `--allow=all` is explicit opt-in |
| `vyron-real` executable | Packaged argv[0] alias of `vyron`; not a distinct runtime |
