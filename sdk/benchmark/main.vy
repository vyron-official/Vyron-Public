package benchmark

import time
import exception

# Runs work() `iterations` times; returns total and per-call milliseconds.
public sig measure(label: String, work, iterations: Int = 1000) {
  if iterations <= 0 { throw new exception.RuntimeException("iterations must be positive") }
  let start = time.monotonic_ms()
  var i = 0
  while i < iterations {
    work()
    i = i + 1
  }
  let total = time.monotonic_ms() - start
  return {"label": label, "iterations": iterations, "total_ms": total, "ms_per_op": float(total) / float(iterations)}
}
