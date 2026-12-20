# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package benchmark

import exception

# benchmark - exact timing, statistics and readable results for Vyron programs.
#
#   import benchmark
#
#   benchmark.bench("sort", () => sort(items))     # exact per-call time
#   benchmark.print_table()                        # colored, explained table
#
# Or annotate a zero-argument function (needs `import benchmark`):
#
#   @benchmarked("sort 1000 items")                # generates bench_<function>()
#   sig sort_items() { ... }
#
#   @benchmarked_run                               # measures when the program
#   sig parse_config() { ... }                     # reaches its end and prints
#                                                  # a one-line result
#
# Why bench() is exact for very fast code: one call of a fast function takes far
# less time than reading the clock, so timing single calls mostly measures the
# timer. bench() instead (1) times thousands of calls in one batch until the
# batch lasts several milliseconds, (2) measures the cost of the loop and call
# itself with an empty function and subtracts it, and (3) keeps fractions of a
# nanosecond. The result is the net time of one call of your function.
#
# The native implementation is loaded through VNI from native/benchmark.so
# (src/native_modules/benchmark/benchmark.cpp). The host prefixes every
# registered function with the module name, so "start" is "benchmark.start".
# All durations are monotonic nanoseconds; each label keeps its most recent
# 65536 samples. The module is safe to use from several threads.
#
# Output colors follow the Vyron Dark+ shell theme. print_table() and
# print_line() color the text only when stdout is a color terminal; NO_COLOR
# disables colors and FORCE_COLOR forces them. The table is fitted to the
# terminal width every time it is printed, so run print_table() again after
# resizing the window or changing the font size.

# ---------------------------------------------------------------------------
# Native bindings (low level)
# ---------------------------------------------------------------------------

# Starts a timer for `label` and returns its token.
public native sig start(label: String) -> Int = "benchmark.start"

# Stops the timer, records the sample under its label and returns the elapsed
# nanoseconds. Fails if the token is unknown or already stopped.
public native sig stop(token: Int) -> Int = "benchmark.stop"

# Discards a running timer without recording a sample. True if it existed.
public native sig cancel(token: Int) -> Bool = "benchmark.cancel"

# Adds an externally measured sample (Int or Float nanoseconds, not negative).
# Floats keep their fraction, for example 0.37 ns per call.
public native sig add_sample(label: String, ns) = "benchmark.add_sample"

# Attaches a short remark to a label; it is printed under the table.
public native sig set_note(label: String, text: String) = "benchmark.set_note"

# Drops all running timers, samples and notes.
public native sig clear() = "benchmark.clear"

# Forgets the samples and note of one label. True if the label had samples.
public native sig clear_label(label: String) -> Bool = "benchmark.clear_label"

# Monotonic clock reading in nanoseconds (only meaningful as a difference).
public native sig now_ns() -> Int = "benchmark.now_ns"

# Smallest tick of the clock in nanoseconds.
public native sig resolution_ns() -> Int = "benchmark.resolution_ns"

# Number of timers started but not yet stopped or cancelled.
public native sig active_count() -> Int = "benchmark.active_count"

# Number of completed samples recorded for `label` (0 if none).
public native sig sample_count(label: String) -> Int = "benchmark.sample_count"

# Labels that have samples, sorted.
public native sig labels() = "benchmark.labels"

# Summary object for `label` with fields: label, samples, total_ns, min_ns,
# mean_ns, median_ns, p95_ns, p99_ns, max_ns, stddev_ns, ops_per_sec (from the
# median), cv (stddev / mean) and note. Fails if there are no samples.
public native sig stats(label: String) = "benchmark.stats"

# CSV report of every label (nanoseconds, three decimals):
# label,samples,total_ns,min_ns,mean_ns,median_ns,p95_ns,max_ns,stddev_ns
public native sig report() -> String = "benchmark.report"

# Comparison table (no trailing newline), fitted to the current terminal width.
# unit is "auto", "ns", "us", "ms" or "s"; "auto" picks ms or s when the results
# are large enough. explain = false returns only the table and notes.
public native sig table_native(color: Bool, unit: String, explain: Bool) -> String = "benchmark.table"

# One-line plain-language summary of a label (no trailing newline).
public native sig line(label: String, color: Bool) -> String = "benchmark.line"

# True when stdout is a color terminal and NO_COLOR is not set.
public native sig color_enabled() -> Bool = "benchmark.color_enabled"

# Columns the table layout is using right now.
public native sig terminal_width() -> Int = "benchmark.terminal_width"

# Human readable duration: format_ns(1500) is "1.50 us".
public native sig format_ns(ns) -> String = "benchmark.format_ns"

# Estimated native cost of one start()/stop() pair, in nanoseconds.
public native sig overhead_ns() -> Int = "benchmark.overhead_ns"

# ---------------------------------------------------------------------------
# Exact measurement
# ---------------------------------------------------------------------------

# Runs `runs` batches of `batch` calls and records every batch as one sample
# (average nanoseconds per call) under `label`.
sig run_batches(label: String, work, batch: Int, runs: Int) -> Void {
  for r in range(runs) {
    let began = now_ns()
    for i in range(batch) { work() }
    add_sample(label, float(now_ns() - began) / float(batch))
  }
}

# Measures the exact per-call time of work() and records it under `label`.
#
#   samples    how many batches are timed (each one is one sample)
#   target_ms  how long one batch should last; longer batches make the clock
#              and call overhead negligible (5 ms is plenty for most code)
#
# Steps: calibrate the batch size (this also warms up the JIT), measure the cost
# of the loop and call with an empty function, time `samples` batches of work()
# and subtract that cost from every sample, then check that the cost did not
# drift. Samples recorded earlier under `label` are discarded. Returns
# stats(label); a note about the calibration is attached to the label.
public sig bench(label: String, work, samples: Int = 30, target_ms: Int = 5) {
  if samples < 2 {
    throw new exception.ArgumentException("bench: samples must be at least 2")
  }
  if target_ms < 1 {
    throw new exception.ArgumentException("bench: target_ms must be at least 1")
  }
  let before_label = "~benchmark loop overhead before~"
  let after_label = "~benchmark loop overhead after~"
  clear_label(label)
  clear_label(before_label)
  clear_label(after_label)
  let target = target_ms * 1000000

  # 1. Calibrate: grow the batch until one batch lasts about target_ms.
  var batch = 1
  while true {
    let began = now_ns()
    for i in range(batch) { work() }
    let spent = now_ns() - began
    if spent >= target || batch >= 1000000000 { break }
    var next = batch * 2
    if spent > 0 {
      let wanted = int(float(batch) * float(target) * 1.2 / float(spent)) + 1
      if wanted > next { next = wanted }
    }
    if next > batch * 100 { next = batch * 100 }
    batch = next
  }
  # Two more unmeasured batches so compiled code is hot before timing starts.
  for w in range(2) {
    for i in range(batch) { work() }
  }

  # 2. Cost of the loop and the call itself, measured with an empty function.
  let nothing = () => 0
  run_batches(before_label, nothing, batch, 7)
  let overhead = stats(before_label).median_ns

  # 3. The real measurement, net of that cost.
  for s in range(samples) {
    let began = now_ns()
    for i in range(batch) { work() }
    let per_call = float(now_ns() - began) / float(batch)
    var net = per_call - overhead
    if net < 0.0 { net = 0.0 }
    add_sample(label, net)
  }

  # 4. Did the overhead drift while we measured?
  run_batches(after_label, nothing, batch, 7)
  let overhead_after = stats(after_label).median_ns
  clear_label(before_label)
  clear_label(after_label)

  var text = str(batch) + " calls per sample x " + str(samples) + " samples; loop and call overhead of " +
             format_ns(overhead) + " per call removed"
  let drift = overhead_after - overhead
  if drift > overhead * 0.25 || 0.0 - drift > overhead * 0.25 {
    text = text + "; that overhead drifted to " + format_ns(overhead_after) + ", so rerun for a steadier result"
  }
  let result = stats(label)
  if result.median_ns <= 0.0 {
    text = text + "; faster than the loop overhead, so the real time is below what can be measured"
  }
  set_note(label, text)
  return stats(label)
}

# The label used for a generated case: `label` when given, else the function name.
sig case_label(target: String, label: String) -> String {
  if label == "" { return target }
  return label
}

# Used by @benchmarked: bench() under the function name or the given label.
public sig bench_case(target: String, label: String, samples: Int, target_ms: Int, work) {
  return bench(case_label(target, label), work, samples, target_ms)
}

# Used by @benchmarked_run: bench_case() and print the one-line result.
public sig run_case(target: String, label: String, samples: Int, target_ms: Int, work) {
  let name = case_label(target, label)
  let result = bench(name, work, samples, target_ms)
  println(line(name, color_enabled()))
  return result
}

# ---------------------------------------------------------------------------
# Annotations (they are expanded in your file: `import benchmark` is required)
# ---------------------------------------------------------------------------

# @benchmarked("label", samples, target_ms) on a function that takes no
# arguments generates `bench_<function>()`, which runs bench() on it and returns
# the stats object. All three arguments are optional.
@target(function)
@retention(source)
public annotation sig benchmarked(label: String = "", samples: String = "30", target_ms: String = "5") = """
sig bench_${target}() {
  return benchmark.bench_case("${target}", "${label}", ${samples}, ${target_ms}, () => ${target}())
}
"""

# @benchmarked_run measures a zero-argument function when execution reaches the
# end of the file and prints a one-line result (use print_table() for the full
# table). Handy for a quick check of one function.
@target(function)
@retention(source)
public annotation sig benchmarked_run(label: String = "", samples: String = "30", target_ms: String = "5") = """
benchmark.run_case("${target}", "${label}", ${samples}, ${target_ms}, () => ${target}())
"""

# ---------------------------------------------------------------------------
# Simple timing helpers
# ---------------------------------------------------------------------------

# Calls work() once, records its duration under `label` and returns its result.
# If work() throws, nothing is recorded and the error is rethrown. One call
# includes the timer overhead; use bench() for very fast code.
public sig time(label: String, work) {
  let token = start(label)
  try {
    let result = work()
    stop(token)
    return result
  } catch e {
    cancel(token)
    throw e
  }
}

# `warmup` unmeasured calls, then `iterations` individually timed calls.
# Samples already recorded under `label` are discarded first. Returns
# stats(label). Prefer bench() for code that runs in microseconds or less.
public sig measure(label: String, work, iterations: Int = 100, warmup: Int = 10) {
  if iterations < 1 {
    throw new exception.ArgumentException("measure: iterations must be at least 1")
  }
  if warmup < 0 {
    throw new exception.ArgumentException("measure: warmup must not be negative")
  }
  clear_label(label)
  for i in range(warmup) { work() }
  for i in range(iterations) { time(label, work) }
  return stats(label)
}

# A manually stopped timer for code that is not a single callable:
#
#   let t = new benchmark.Timer("load")
#   ... work ...
#   t.finish()
public class Timer {
  private var name: String = ""
  private var token: Int = 0

  init(label: String) {
    this.name = label
    this.token = start(label)
  }

  public sig label() -> String { return this.name }

  public sig is_running() -> Bool { return this.token != 0 }

  # Stops the timer, records the sample and returns the elapsed nanoseconds.
  public sig finish() -> Int {
    if this.token == 0 {
      throw new exception.RuntimeException("benchmark.Timer: timer already finished or discarded")
    }
    let running = this.token
    this.token = 0
    return stop(running)
  }

  # Abandons the timer without recording a sample.
  public sig discard() -> Void {
    if this.token != 0 {
      cancel(this.token)
      this.token = 0
    }
  }
}

# ---------------------------------------------------------------------------
# Reporting
# ---------------------------------------------------------------------------

# The comparison table as text. unit is "auto", "ns", "us", "ms" or "s".
public sig table(color: Bool, unit: String = "auto", explain: Bool = true) -> String {
  return table_native(color, unit, explain)
}

# Prints the comparison table, colored when stdout is a color terminal. Times
# are shown in one unit (ms or s when the results are large enough) and, with
# explain = true, followed by plain-unit conversions and a guide to the columns.
public sig print_table(unit: String = "auto", explain: Bool = true) -> Void {
  println(table_native(color_enabled(), unit, explain))
}

# Prints the one-line summary of a label.
public sig print_line(label: String) -> Void {
  println(line(label, color_enabled()))
}

# Prints the CSV report.
public sig print_report() -> Void {
  println(report())
}

# One-line summary of a label as plain text, without colors.
public sig describe(label: String) -> String {
  return line(label, false)
}

