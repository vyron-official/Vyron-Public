# Vyron 0.9.9-beta.2 — verification report

**Verification date:** 2026-12-20  
**Host:** Linux x86-64  
**Build command:** `bash ./build.sh --job=8`  
**Scope:** the updated private source tree in this archive. This report does not claim validation on platforms that were not available in this environment.

## Build result

The final incremental production rebuild completed with exit status 0 and eight parallel jobs selected. The changed compiler translation unit was rebuilt and the runtime/JIT executables linked successfully. The build reports 65 source files discovered, 1 rebuilt in the final incremental pass and 64 reused from the valid build cache. The packaging step produced the Linux x86-64 tar.gz, ZIP and amd64 DEB outputs. Compiler warnings remain; no fatal compile or link errors occurred.

The build also includes `vyron-real` in the distribution. It is an argv[0] alias of the primary VVM executable, not an independent runtime. `build.sh` accepts both `--job=N` and `--jobs=N`.

## Language migration and features

- `sig` is the only function-declaration keyword. The removed legacy spelling is not tokenized as a keyword and remains an ordinary identifier.
- Function declarations, operators, lambdas, standard-library source, examples, tests and Markdown references were migrated to `sig`.
- Class construction works without `new`; the explicit `new` spelling remains supported.
- Interface instance default methods and static interface helper methods with bodies are supported. `super` delegation from an interface default remains unsupported.
- A regression test uses the removed legacy spelling as an ordinary identifier, calls a `sig` function, and expects `42`.

## Runtime and security tests

| Test | Result | Notes |
|---|---:|---|
| Unit/language/integration/property/regression/platform-module suite | 22/22 in JIT and 22/22 in interpreter mode | `VYRON_ALLOW=all` used by the test harness; host-level policy tests run separately |
| Android native-library integration | SKIPPED | Host is not Android and `VYRON_NATIVE_DIR` was not set |
| Specification examples | 18/18 PASS | Includes `sig`, former keyword as identifier, direct class construction, interface instance/static methods |
| VM/JIT parity | 17/17 PASS | Includes deoptimization, replay, GC and constructor-overflow cases |
| Capability checks | 27/27 PASS | Includes no-flags default sandbox, deny paths, environment/process/FFI, `.vyc` policy and limits |
| Policy tests | 14/14 PASS | Includes `--policy`, `--deny`, `VYRON_DENY`, deny precedence and `--explain` |
| Interactive shell PTY smoke | PASS | Interactive submission and exit; not a complete editor/keybinding test |
| `vyron-real --version` | PASS | Distribution alias reports the same VVM version |

The default capability mode is now deny-by-default, including programs with no header or runner flags. Runtime policy enforcement starts fail-closed. `--allow=all` is the explicit full-access opt-in; deny rules still override grants.

## KyronJIT sanitizer tests

Standalone KyronJIT CTest on Linux x86-64:

| Configuration | Result |
|---|---:|
| Normal | 2/2 PASS |
| AddressSanitizer + UndefinedBehaviorSanitizer | 2/2 PASS |
| ThreadSanitizer | 2/2 PASS |

The previously reported `test_loop_carried_register_liveness` crash did not reproduce in the standalone ASan+UBSan run. These results do not represent a fully instrumented Vyron VM.

## Known limits not closed by this change

- **Native FFI confinement:** in-process capability checks cannot constrain arbitrary native instructions. Granting `ffi` crosses a trust boundary. True confinement requires OS-level process isolation and careful native-module policy; it is not claimed here.
- **JIT in sandbox:** sandboxed execution still disables JIT because native-call permission attribution depends on interpreter call frames. JIT has not been re-enabled in sandbox mode; doing so without equivalent guards would weaken security.
- **Precompiled `.vyc`:** bytecode does not inherit standard-library-origin trust. Native `net`/`curl` calls from `.vyc` can require `--allow=ffi` under policy.
- **Resource isolation:** time and memory limits apply to the process as a whole; threads/tasks share the same budget. Independent per-task quotas are not implemented.
- **External review:** no independent third-party sandbox/security review has been performed. This cannot be represented as completed by local tests.
- **Annotation literals:** annotation templates and AST hooks exist, but arbitrary user-defined preprocessing of string-literal contents is not implemented beyond the existing annotation mechanisms.
- **Interface `super`:** static interface helper methods with bodies now work; `super` delegation from an interface default remains unsupported.
- **Shell editor:** PTY interaction works, but mouse selection and multi-cursor editing are not implemented. Auto-pairing is disabled during paste when bracketed-paste support is unavailable.
- **Platform coverage:** Termux/aarch64, macOS, real Windows hardware/JIT, BSD and other untested targets still need native testing. Windows cross-builds/workflows do not substitute for real-hardware validation.
- **Sanitizers:** full Vyron ASan+UBSan and full-VM ThreadSanitizer results remain pending. Only standalone KyronJIT sanitizer results are reported above.
- **Native bundle provenance:** the staged `std/native/aarch64/` binaries have unverified provenance and incomplete licence notices; they are excluded from the public distribution.

This report verifies the listed Linux x86-64 behavior only. It does not certify cross-platform readiness, arbitrary native-code isolation, complete VM thread/memory safety or a third-party security review.
