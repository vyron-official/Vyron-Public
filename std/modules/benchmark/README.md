# benchmark native module

`module.toml` declares this VNI module as an autoload module. The release
`build.sh` compiles `src/native_modules/benchmark/benchmark.cpp` into the
platform-specific library under `native/`. See `docs/BENCHMARKING.md` for the
Vyron API, usage, statistics and measurement rules.
