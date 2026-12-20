# Vyron 0.9.9-beta.2 — release notes

## New
- **Function signatures.** `sig` is the only function-declaration keyword. The removed legacy spelling is an ordinary identifier, not a keyword.
- **Direct class construction.** `User(name)` constructs an instance and invokes `init`; `new User(name)` remains accepted.
- **Interface methods.** Instance defaults are inherited by implementing classes; static interface helper methods with bodies are callable through the interface name. Interface-default `super` delegation remains unsupported.
- **Deny-by-default execution.** Every program starts in sandbox mode unless the program or runner explicitly grants capabilities. `--allow=all` is the deliberate full-access opt-in. Native FFI remains a trust boundary.
- **User-defined sandbox rules.** `--policy file`, `--deny=SPEC`, `VYRON_POLICY`, `VYRON_DENY`. Deny rules always win. See `docs/SANDBOX.md`.
- **Shell redesign.** Dark+ colouring, auto-closing pairs with type-over, block expansion on Enter. See `docs/SHELL.md`.

- **`--explain` and `--show-perms`.** List everything a program can touch (or print it at startup). The about text now leads with: *the language where code can only do what it declares.*

## Carried over from 0.9.9-beta.1
Operator overloading, `is module.Type`, reserved constants, licence change, automated publish pipeline.

## Linux x86-64 validation (2026-12-20)
- `bash ./build.sh --job=8`: final incremental rebuild passed with exit status 0; eight jobs were selected. The changed compiler translation unit rebuilt and the runtime/JIT binaries linked. The build produced the Linux tar.gz, ZIP and amd64 DEB package outputs. Warnings remain; no fatal compile or link errors occurred.
- Runtime suite: 22 checks passed in JIT mode and 22 in interpreter mode. The Android-only native library integration test was skipped because this host is not Android and `VYRON_NATIVE_DIR` was not set.
- Specification examples: 18/18 passed, including the legacy-token identifier regression, `sig`, direct construction, interface instance defaults and static interface helpers.
- VM/JIT parity: 17/17 passed. Capability checks: 27/27 passed. Policy/deny/explain checks: 14/14 passed. Interactive shell PTY smoke: passed.
- Standalone KyronJIT CTest previously passed 2/2 normally, 2/2 ASan+UBSan and 2/2 ThreadSanitizer; the loop-carried-register finding did not reproduce.
- Full Vyron ASan/UBSan, full-VM ThreadSanitizer, Termux, macOS and real Windows runtime/JIT runs are not claimed as locally verified. See `docs/KNOWN_LIMITS.md` and `docs/TEST_RESULTS_0.9.9-beta.2.md`.
- `vyron-real` is included in the build distribution as an argv[0] alias of the main VVM host.
