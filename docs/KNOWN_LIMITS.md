# Known limits

- The source archive does not ship prebuilt `vyron`, `vyron-real`, `vyronc`, `vyronjit`, or `libvyronvm.so` binaries. Run `./build.sh --job=8` to build the current host; `vyron-real` is a packaged argv[0] alias of the native `vyron` host.
- `throws` is a keyword, so the SDK assertion is named `raises`.
- `sdk.*` imports resolve from the working directory; run from the project root.
- `sdk.benchmark` has millisecond resolution; use many iterations.
- `sdk.vni` needs a C compiler and `--native-lib sdk/vni/native/hello.so`.
- Windows (x86-64, ARM64) builds with `./build-cross.sh` and includes KyronJIT, linked into `vyron.exe`/`vyronc.exe` (plus `vyronjit.exe`). The x86-64 Win64-ABI code path was checked by disassembly and the shared test-suite on a Linux host only; it has not been run on a real Windows machine. Windows ARM64 JIT frames register prologue unwind info (no epilogue scopes), also unverified on real hardware.
- Windows can auto-rebuild native modules when `g++`, `clang` or `zig` is on PATH; `cffi` still needs libffi and must be rebuilt with `build-cross.sh`.
- BSD and other POSIX systems (FreeBSD, NetBSD, OpenBSD, DragonFly, illumos, Haiku) use the generic VNI dlopen path; KyronJIT needs a x86-64 or AArch64 CPU and an OS with executable-memory mapping.
- `signal.set_handler` callbacks and `keyboard` key handlers run at VM safe points (calls, returns, allocations); a tight pure-arithmetic loop delays them. `signal.pending()` always works.
- `terminal.*` returns `false` and writes nothing when stdout is not a terminal.
- Default mode is deny-by-default sandboxing, including programs with no header or runner flags. `--allow=all` is an explicit host-trust opt-in and should only be used for code you control.
- Arbitrary native code cannot be confined by Vyron's in-process capability checks. Granting `ffi` is an explicit trust-boundary crossing: treat the loaded library and every caller of it as fully trusted. Curated stdlib modules are listed in `docs/CAPABILITIES.md`. An OS-level process sandbox or independent security review is still required for hostile native modules.
- Precompiled `.vyc` files get no stdlib-origin trust, so `net`/`curl` natives inside a `.vyc` need `--allow=ffi` under a policy; run from source instead.
- `--max-time` / `--max-memory` apply to the process as a whole (POSIX: setrlimit + watchdog; Windows: Job Object + watchdog); child threads/tasks share the same process budget rather than receiving isolated quotas. Exceeding memory ends the run with an out-of-memory runtime error.
- Sandboxed runs disable the JIT.
- Linux x86-64 validation on 2026-12-20 passed the runtime suite, 18/18 specification examples, 17/17 VM/JIT parity cases, 27/27 capability checks, 14/14 policy checks and the interactive-shell PTY smoke test. See `docs/TEST_RESULTS_0.9.9-beta.2.md`. The Android-native integration tests were skipped because this host is not Android and no `VYRON_NATIVE_DIR` was supplied.
- Standalone KyronJIT CTest passes 2/2 normally, 2/2 under ASan+UBSan, and 2/2 under ThreadSanitizer on Linux x86-64. The formerly reported `test_loop_carried_register_liveness` sanitizer crash did not reproduce against this source snapshot. A full Vyron ASan+UBSan run was not completed locally: this container killed `cc1plus` while compiling `src/compiler/compiler.cpp` with both eight and two jobs. No full-VM sanitizer runtime result is claimed; the GitHub sanitizer workflow is configured to run at two jobs on a larger runner.
- `record` and `extension` are reserved words that this release rejects.
- `sig` is the only function-declaration keyword. The removed legacy spelling is not recognized as a declaration keyword and remains available as an ordinary identifier.
- Class construction supports `ClassName(args)`; `new ClassName(args)` remains supported as a compatibility spelling.

- The staged Android/ARM64 files under `std/native/aarch64/` are Termux binaries. The original package manifests and complete upstream licence payloads were not supplied, and the libjpeg-turbo `README.ijg` notice is missing. The public publication tree therefore excludes this directory. Do not redistribute these binaries as a legally audited bundle until provenance and notices are verified. Bundled `libcurl.so` also depends on Termux-provided nghttp3, ngtcp2, nghttp2 and libssh2 libraries not present in this archive.

## 0.9.9-beta.2 additions

- Interface default methods, `--policy`, direct `--deny` and `VYRON_DENY`, `--explain`, and a PTY-driven interactive-shell submission/exit were executed successfully on Linux x86-64. The PTY smoke test does not claim mouse selection, multi-cursor editing, or every keybinding is verified. Do not infer native-platform validation from Linux results.
- Interface default instance methods and static interface helper methods with bodies are supported. `super` dispatch from an interface default is still unsupported; use an explicit helper on a concrete implementing class where parent-default delegation is required.
- Policy files cover the same capabilities as `--allow`; there is no rule for individual stdlib modules.
- Shell auto-pairing is off while text is pasted without bracketed-paste support; mouse selection and multi-cursor editing are not implemented.
- Annotation processing supports source-template expansion (including `@generate_function`, `@generate_constant`, and `@generate_variable`), custom `annotation sig` templates, and AST-lowered runtime hooks such as `@on(call)`, `@on(return)`, `@on(read)`, and `@on(write)`. It does not provide a general user-defined transformation stage over arbitrary string-literal contents; string-literal processing remains the built-in `StringProcessor` behavior.
- This local 0.9.9-beta.2 validation is Linux x86-64 only. Termux (aarch64), macOS, Windows (including real Windows JIT execution), and other targets still require their native CI/device runs. Windows native-module rebuilds also require `g++`, `clang` or `zig`; CFFI requires libffi.
- `vyron-real` is provided as an argv[0] alias of the primary VVM host. It is not a separate runtime or a second execution engine.

<!-- vyron-known-limits-2:begin -->
- `--no-sandbox` (or `VYRON_SANDBOX=0`) is full trust: only `--deny` rules still
  apply. Use it only for code you wrote or fully trust.
- A hard link inside a granted directory that points at a file elsewhere is the
  same file. Grant only directories you control.
- The sandbox has not had an independent security audit.
<!-- vyron-known-limits-2:end -->
