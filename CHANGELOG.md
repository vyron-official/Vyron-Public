## 0.9.9-beta.2 — language compatibility updates

- Made `sig` the only function-declaration keyword; the legacy declaration spelling is no longer recognized.
- Class names are callable: `User(name)` constructs an instance and invokes the matching `init` constructor. The explicit `new User(name)` spelling remains accepted for compatibility.
- Added an explicit `--job=N` alias for `--jobs=N` in `build.sh`.

# Changelog

## 0.9.9-beta.2

- **Interface default methods:** an interface method with a body is a default implementation inherited by every implementing class (the VM already resolved them; the compiler now accepts and compiles them). Example `examples/interface_default.vy`, test `tests/spec/interface_default.vy`.
- **User-defined sandbox rules:** `--policy <file>` loads `allow`/`deny` rules (aliases accept/reject), `--deny=SPEC` adds one-off denies; deny always wins; `VYRON_POLICY` / `VYRON_DENY` environment forms; malformed rules report `file:line`. Tests in `tests/capabilities/policy.sh`.
- **Shell redesign:** Vyron Dark+ syntax colouring, IDE-style auto-closing brackets and quotes with type-over, Enter between `{}` opens an indented block. See `docs/SHELL.md`.
- `vyron --explain app.vy` lists every capability a program can touch and exits; `--show-perms` prints them at startup. About/README lead with the new tagline.
- **Vyron for AI agents:** `vyron-agent` runner (snippets or files, time/memory limits, JSON output, audit log), `packaging/agent-setup.sh` one-command setup, ready-made policies `strict`, `readonly`, `workspace`, `web` in `policies/`, and `docs/AGENTS.md`.
- **Licence clarity:** LICENSE Section 13 (AI agents, hosted execution, delivered programs, evaluation), plain-language `docs/LICENSING.md`, `docs/COMMERCIAL.md`.
- Fix: user deny rules no longer block the runtime's own standard-library loading (`deny env`, `deny fs.read`).
- Version bump; CLI `about` licence text corrected.
- Not runtime-tested in the build environment: these changes were syntax-checked only. Run `./build.sh`, `tests/run.sh`, `tests/capabilities/policy.sh` before releasing.

## 0.9.9-beta.1

- Proprietary licence (Vyron Commercial License 1.0); earlier releases keep the licence they shipped with.
- Operator overloading for all operators through `operator sig`.
- `is module.Type`, reserved constants (`__name __main __file __dir __line __class __version`) and `current()`.
- Automated build -> sanitize -> release -> publish pipeline (`scripts/vyron-release.sh`) with a leak scanner.
- Housekeeping: CLI `about` text now names the correct licence; stale 0.9.8 version strings in `std/`, docs and notices updated; `docs/ROADMAP.md` and `docs/STATUS.md` added.


## 0.9.8-beta.2

- Installed copies find the standard library without environment variables.
- Native module sources now live only in `std/`, and packages keep them.
- Installers run `vyron doctor --fix`; added uninstallers.
- Fixed the archive installer linking to a deleted temporary folder.
- Added a Termux (aarch64) release build.

## 0.9.8-beta.1
- Fix macOS CI build: the root `VERSION` file shadowed the C++ `<version>` header on case-insensitive filesystems (`-I<root>`). It is now `RELEASE_VERSION`.
- `vyron --version` now prints `Vyron X.Y.Z (<id> <date>) (built from a source tarball|a git checkout)`, like rustc. The id is the git short hash, or a source hash for tarballs.
- CI: capability and spec tests run only after a successful build.
- Release pipeline: `release.yml` builds every platform on a `v*` tag, publishes the GitHub release, and publishes an apt repository plus `install.sh`/`install.ps1` to GitHub Pages (`pkg install vyron`, `apt install vyron`).
- macOS: ported `net` to BSD sockets; `cffi` Mach-O parser, libc lookup and SDK build fixes.
- `vyron --version` now says where the binary was built, e.g. `Vyron 0.9.8-beta.1 (2026-12-16, built on x86_64-linux by github-actions) [aarch64-windows]` (`--version=full` adds `build-host` and `built-by`). Set `VYRON_BUILD_HOST`, `VYRON_BUILT_BY` or `VYRON_BUILD_ID` to override or extend it.
- CI: GitHub Actions workflow builds Linux (x86-64, arm64), macOS (arm64, Intel) and Windows (x86-64, ARM64) and runs the test suites.
- Fixed KyronJIT failing to compile on every aarch64 target (`unwind_info_` was declared only in the x86-64 assembler); this broke Apple Silicon and Linux arm64 builds.
- Fixed the runtime cffi rebuild linking the bundled Android `libffi.so` on non-Android hosts (Linux arm64 `invalid ELF header`); it is now Android-only. `sync.cpp` now ships next to the sync module so macOS can rebuild it.
- `tests/run.sh` skips `native_lib_test.vy` off Android unless `VYRON_NATIVE_DIR` is set.
- Added release governance files, root licence/notice (Apache-2.0 at the time; replaced by the Vyron Commercial License 1.0 in 0.9.9-beta.1), CI workflow, publication instructions, and evidence-backed Linux x86-64 validation notes.
- Added a preliminary inventory of staged Android/ARM64 third-party native libraries; package provenance and complete upstream notice review remain open.
- Added the missing `sdk/vni/native/hello.c` VNI example and made the SDK plugin build script create its output directory; this unblocks the SDK VNI integration test on a clean source checkout.
- Fixed `tests/capabilities/run.sh` so default and relative executable paths are resolved before the script enters its temporary test directory.
- KyronJIT now runs on Windows x86-64 (Win64 ABI: shadow space, rcx/rdx/r8/r9 marshaling, callee-saved rdi/rsi, SEH unwind info via RtlAddFunctionTable) and Windows ARM64. Windows packages link the backend statically (`VYRON_JIT_STATIC_BACKEND`) and ship `vyronjit.exe`.
- KyronJIT executable memory is portable: VirtualAlloc/VirtualProtect on Windows, MAP_JIT + `pthread_jit_write_protect_np` on Apple Silicon, mmap/mprotect elsewhere (BSDs included). CMake no longer rejects non-Linux hosts.
- `--max-time` / `--max-memory` now work on Windows. Native-module auto-rebuild works on Windows (needs a MinGW/clang/zig compiler), Windows ARM64 JIT code registers unwind info, and the File plugin has a Windows `mkstemp` fallback.
- VNI: BSD/illumos/Haiku and other POSIX-like systems get real dynamic-library loading instead of an unsupported stub.
- cffi: universal (fat) Mach-O libraries can be enumerated.
- New identity: *Write once. Run anywhere. Trust what you run.* (`about`, `help`, README, `docs/IDENTITY.md`).
- Capabilities: programs declare needs with `#! requires fs.read:./data net:host:443 ...`; the VM enforces them for files, environment, processes, sockets and native code (`include/runtime/capability.h`).
- `vyron --sandbox`, `--allow`, `--allow-declared`, `--strict`, `--max-time`, `--max-memory`; `vyron perms <file>`.
- `.vyc` format 11 stores declared permissions (formats 3-10 still readable); `vyronc info` shows them.
- New stdlib module `capabilities`; `net` and `curl` check hosts (curl: http(s) only, no cross-host redirects without a broad grant, `download` needs `fs.write`).
- Bytecode never receives stdlib-origin trust; sandboxed programs run without the JIT.
- Added `docs/SPECIFICATION.md` (examples verified by `tests/spec/run_spec.sh`) and `tests/capabilities/run.sh`.
- First beta. Version strings unified.
- Fixed: `fs`, `terminal`, `keyboard` and `signal` natives were declared but never registered; they are now implemented in `src/vm/vm_platform_builtins.cpp` (with regression test `tests/regression/platform_modules_test.vy`).
- Packages now include the SDK and consolidated docs.
- Docs reorganised under `docs/`; internal reports and generated per-module READMEs removed.

### Earlier 0.9.8 changes

- Threads: `thread.spawn` moves arguments in as deep copies and gives workers
  private copies of mutable globals; frozen (`let`) data is shared zero-copy.
- New `sync` module: Atomic, AtomicBool, Mutex, RwLock, Channel, Once,
  WaitGroup, Barrier, parallel_map (native part: src/native_modules/sync).
- Worker threads can load native (VNI) modules.
- JIT: loops that create closures/refs inside functions stay interpreted
  (fixes "Relational operators require compatible ..." with captured loop vars).
- match/when: `=>` accepted as an arm arrow; a malformed arm no longer hangs the
  parser; range patterns without `in` (1..9, 'a'..'f'); Char/String ranges.
- `vyron about` and IDENTITY.md.

## Native builtin registration fix
- Added src/vm/vm_platform_builtins.cpp: VM handlers for the previously unregistered
  `fs`, `terminal`, `keyboard` and `signal` module natives (36 functions).
- callBuiltinModuleApi() now dispatches those names; signal.set_handler() callbacks run
  at VM slow-path safe points (calls/returns/allocations), signal.pending() polls anywhere.
- std/modules/fs/fs.vy is legacy/unused (module source is main.vy).

### Earlier fixes

## Fixed: local in `finally` rejected as duplicate (VY3101)

    sig f() -> Int { try { return 1 } finally { var i = 41 } }

- Cause: the `finally` suite is inlined once per exit path (normal, return/break/continue,
  exception), and the copies shared a lexical scope.
- Fix: each copy gets its own scope (`src/compiler/compiler.cpp`, `emit_finally` and
  `register_finally`).
- Tests: `tests/regression/core_test.vy` (return, break, continue).
