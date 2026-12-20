# native_lib

Path and ownership helpers for shared libraries consumed through CFFI. `SharedLibrary` owns its `cffi.open` handle and exposes `has`, `symbols`, `id`, `name`, and `close`. It locates the installed standard-library root from the executable path, or uses `VYRON_STDLIB_ROOT` / `VYRON_STDLIB`.

The bundled `native/aarch64` directory is Android/Termux AArch64 only. Other targets must set `VYRON_NATIVE_DIR` to a directory containing ABI-compatible shared libraries. A compatible library may have additional runtime dependencies that must also be installed.
