# Vyron SDK

The SDK ships in the package under `share/vyron/<version>/sdk` and in the source tree under `sdk/`. Native-plugin headers: `include/vni/vyron_native.h`.


Run from the project root (imports resolve against the working directory).

| Import | API |
|---|---|
| `sdk.testing` | `new testing.Suite(name).test(label, fn)`, `.done()`, `eq`, `ok`, `raises`, `for_all` |
| `sdk.benchmark` | `measure(label, fn, iterations)` |
| `sdk.cli` | `new cli.Cli(name).command(name, fn)`, `.run(argv)` |
| `sdk.app` | `new app.App().on_start/on_stop/run` |
| `sdk.vni` | example C plugin: `sh sdk/vni/build.sh` |

Tests: `sh tests/run.sh [path/to/vyron]`
