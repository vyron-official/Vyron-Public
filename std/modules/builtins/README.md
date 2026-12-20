# Built-in standard packages

Vyron’s built-in packages provide core container types, string operations, map/tuple wrappers, iteration helpers, annotations and exception definitions. These APIs are shipped as source modules and are integrated with VM/runtime primitives.

## Packages

| Package | Role | Reference |
|---|---|---|
| `array` | Mutable generic dynamic array | [`array.md`](array/array.md) |
| `string` | String utilities and native string bridge | [`string/`](string/) |
| `map` | Generic key/value map | [`map/`](map/) |
| `tuple` | Tuple value/view support | [`tuple/`](tuple/) |
| `iteratable` | Iteration protocols/helpers | [`iteratable/`](iteratable/) |
| `exception` | Exception base types and helpers | [`exception/`](exception/) |
| `annotation.vy` | Compiler-facing annotations | Source file |

## Annotation catalogue

`deprecated`, `warn`, `warning`, `compile_error`, `experimental`, `generate`, `generate_function`, `generate_constant`, `generate_variable`, `trace`, `trace_exit`, `on_call`, `on_exit`, `watch`, `watch_read`, `watch_write`, `on_use`, `on_read`, and `on_write`. See `annotation.vy` for their exact macro templates and target semantics.

## Implementation boundary

The built-in packages intentionally use runtime intrinsics for operations such as dynamic array storage, map storage, string allocation and native filesystem access. Do not replace those intrinsic declarations with CFFI calls; the runtime is the implementation provider.
