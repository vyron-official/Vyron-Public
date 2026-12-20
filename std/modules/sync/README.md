# sync - safe shared state between threads

Rule: threads never share mutable data by accident.
`thread.spawn` gives each worker an independent copy of its arguments and of
every `var` global. Deeply frozen (`let`) data is shared without copying.
Deliberate sharing goes through `sync`.

| Tool | Use |
|---|---|
| `Atomic`, `AtomicBool` | lock-free counters/flags (`increment`, `fetch_add`, `compare_and_set`, `update`) |
| `Mutex` | owns a value; use `with(f)` / `update(f)` / `read()` / `write(v)`. Lock is always released; if `f` throws, the value is unchanged |
| `RwLock` | many readers (`read(f)`) or one writer (`write(f)`) |
| `Channel(capacity)` | `send`, `recv`, `recv_or`, `try_send`, `try_recv`, `recv_timeout`, `for_each`, `close` (0 = unbounded) |
| `Once`, `WaitGroup`, `Barrier` | one-time init, wait for N workers, rendezvous |
| `parallel_map(name, items, limit)` | ordered results; every thread joined before return |

Sendable values: nil, Bool, Int, Float, Char, String, nested arrays of those.
Objects and instances are refused with an error. Call `close()` on handle
owners when done. Blocking calls notice thread cancellation.

Note: closures capturing loop variables inside hot loops are now handled
correctly by the JIT (see tests/closure_in_loop_jit.vy).
