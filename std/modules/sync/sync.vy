# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package sync

import thread
import exception

# sync - safe shared state between threads.
#
#   import sync
#
# THE RULE (the same idea as Rust's ownership + Send):
#   A thread never shares MUTABLE data with another thread. thread.spawn hands
#   every argument and every `var` global to the new thread as an independent
#   copy; deeply frozen (`let`) data is shared without copying because nobody
#   can change it. The ONLY way to share changing state on purpose is through
#   this module, and every tool here is safe by construction:
#
#     Atomic / AtomicBool   lock-free counters and flags
#     Mutex                 owns a value; reachable only inside with()/update()
#     RwLock                many readers or one writer
#     Channel               send values between threads (values are copied)
#     Once / WaitGroup / Barrier   one-time init, "wait for N workers", rendezvous
#     parallel_map          run a function over items on worker threads
#
# What can be shared: nil, Bool, Int, Float, Char, String and arrays of those
# (nested). Objects and class instances are refused with an error instead of
# being shared unsafely; convert them to arrays first.
#
# Every handle-owning class has close(): call it when you are done.

private native sig atomic_new(initial: Int) -> Int = "sync.atomic_new"
private native sig atomic_load(handle: Int) -> Int = "sync.atomic_load"
private native sig atomic_store(handle: Int, value: Int) -> Bool = "sync.atomic_store"
private native sig atomic_add(handle: Int, delta: Int) -> Int = "sync.atomic_add"
private native sig atomic_swap(handle: Int, value: Int) -> Int = "sync.atomic_swap"
private native sig atomic_cas(handle: Int, expected: Int, desired: Int) -> Bool = "sync.atomic_cas"
private native sig atomic_free(handle: Int) -> Bool = "sync.atomic_free"

private native sig cell_new(value: Any) -> Int = "sync.cell_new"
private native sig cell_get(handle: Int) -> Any = "sync.cell_get"
private native sig cell_set(handle: Int, value: Any) -> Bool = "sync.cell_set"
private native sig cell_free(handle: Int) -> Bool = "sync.cell_free"

private native sig chan_new(capacity: Int) -> Int = "sync.chan_new"
private native sig chan_send(handle: Int, value: Any, timeout_ms: Int) -> Int = "sync.chan_send"
private native sig chan_recv(handle: Int, timeout_ms: Int) -> Any[] = "sync.chan_recv"
private native sig chan_close(handle: Int) -> Bool = "sync.chan_close"
private native sig chan_len(handle: Int) -> Int = "sync.chan_len"
private native sig chan_is_closed(handle: Int) -> Bool = "sync.chan_is_closed"
private native sig chan_free(handle: Int) -> Bool = "sync.chan_free"

# How long a blocked thread sleeps between checks for a cancellation request.
private let SLICE_MS = 20

private sig check_cancel(what: String) -> Void {
  if thread.cancellation_requested() {
    throw new exception.RuntimeException("sync: " + what + " cancelled")
  }
}

# ---------------------------------------------------------------- Atomic ---

public class Atomic {
  private var h: Int = 0

  init(initial: Int = 0) {
    this.h = atomic_new(initial)
  }

  public sig load() -> Int = atomic_load(this.h)
  public sig store(value: Int) -> Void {
    atomic_store(this.h, value)
  }
  # Adds delta and returns the PREVIOUS value. Wraps on overflow (never UB).
  public sig fetch_add(delta: Int) -> Int = atomic_add(this.h, delta)
  # Adds delta and returns the NEW value.
  public sig add(delta: Int) -> Int = atomic_add(this.h, delta) + delta
  public sig increment() -> Int = atomic_add(this.h, 1) + 1
  public sig decrement() -> Int = atomic_add(this.h, -1) - 1
  public sig swap(value: Int) -> Int = atomic_swap(this.h, value)
  # Stores desired only if the current value equals expected. True on success.
  public sig compare_and_set(expected: Int, desired: Int) -> Bool = atomic_cas(this.h, expected, desired)
  # Atomically applies f(old) -> new until it wins; returns the new value.
  # f must be pure (it can run more than once under contention).
  public sig update(f) -> Int {
    while true {
      let old = atomic_load(this.h)
      let next = f(old)
      if atomic_cas(this.h, old, next) { return next }
    }
    return 0
  }
  public sig close() -> Bool = atomic_free(this.h)
}

public class AtomicBool {
  private var h: Int = 0

  init(initial: Bool = false) {
    this.h = atomic_new(initial ? 1 : 0)
  }

  public sig load() -> Bool = atomic_load(this.h) != 0
  public sig store(value: Bool) -> Void {
    atomic_store(this.h, value ? 1 : 0)
  }
  public sig swap(value: Bool) -> Bool = atomic_swap(this.h, value ? 1 : 0) != 0
  public sig compare_and_set(expected: Bool, desired: Bool) -> Bool = atomic_cas(this.h, expected ? 1 : 0, desired ? 1 : 0)
  public sig close() -> Bool = atomic_free(this.h)
}

# ----------------------------------------------------------------- Mutex ---

# A Mutex OWNS its value. There is no lock()/unlock() to forget: the value is
# only reachable inside with()/update(), and the lock is always released, even
# when your function throws.
#
#   let counter = new sync.Mutex([0])
#   counter.with((v) => { v[0] = v[0] + 1 })        # v is a private copy that
#                                                   # is written back on exit
#   let total = counter.read()[0]
public class Mutex {
  private var h: Int = 0
  private var gate: Int = 0

  init(initial: Any = null) {
    this.h = cell_new(initial)
    this.gate = thread.mutex_create()
  }

  # Runs f(value) while holding the lock. f may change `value` in place; the
  # change is stored when f returns. If f throws, nothing is stored (the value
  # stays exactly as it was) and the lock is released. Returns f's result.
  public sig with(f) -> Any {
    thread.mutex_lock(this.gate)
    try {
      var current = cell_get(this.h)
      let result = f(current)
      cell_set(this.h, current)
      return result
    } finally {
      thread.mutex_unlock(this.gate)
    }
  }

  # Replaces the value with f(old) and returns the new value.
  public sig update(f) -> Any {
    thread.mutex_lock(this.gate)
    try {
      let next = f(cell_get(this.h))
      cell_set(this.h, next)
      return next
    } finally {
      thread.mutex_unlock(this.gate)
    }
  }

  public sig read() -> Any {
    thread.mutex_lock(this.gate)
    try {
      return cell_get(this.h)
    } finally {
      thread.mutex_unlock(this.gate)
    }
  }

  public sig write(value: Any) -> Void {
    thread.mutex_lock(this.gate)
    try {
      cell_set(this.h, value)
    } finally {
      thread.mutex_unlock(this.gate)
    }
  }

  public sig close() -> Bool {
    thread.mutex_destroy(this.gate)
    return cell_free(this.h)
  }
}

# ---------------------------------------------------------------- RwLock ---

# Many readers at once, or exactly one writer. read() receives a private copy
# (changing it has no effect); write() stores the copy it receives.
public class RwLock {
  private var h: Int = 0
  private var gate: Int = 0
  private var changed: Int = 0
  private var readers: Atomic? = null
  private var writer: Atomic? = null

  init(initial: Any = null) {
    this.h = cell_new(initial)
    this.gate = thread.mutex_create()
    this.changed = thread.condition_create()
    this.readers = new Atomic(0)
    this.writer = new Atomic(0)
  }

  public sig read(f) -> Any {
    thread.mutex_lock(this.gate)
    while this.writer.load() != 0 {
      thread.condition_wait(this.changed, this.gate)
    }
    this.readers.increment()
    thread.mutex_unlock(this.gate)
    try {
      return f(cell_get(this.h))
    } finally {
      thread.mutex_lock(this.gate)
      if this.readers.decrement() == 0 { thread.condition_notify_all(this.changed) }
      thread.mutex_unlock(this.gate)
    }
  }

  public sig write(f) -> Any {
    thread.mutex_lock(this.gate)
    while this.writer.load() != 0 or this.readers.load() != 0 {
      thread.condition_wait(this.changed, this.gate)
    }
    this.writer.store(1)
    thread.mutex_unlock(this.gate)
    try {
      var current = cell_get(this.h)
      let result = f(current)
      cell_set(this.h, current)
      return result
    } finally {
      thread.mutex_lock(this.gate)
      this.writer.store(0)
      thread.condition_notify_all(this.changed)
      thread.mutex_unlock(this.gate)
    }
  }

  public sig close() -> Bool {
    thread.mutex_destroy(this.gate)
    thread.condition_destroy(this.changed)
    this.readers.close()
    this.writer.close()
    return cell_free(this.h)
  }
}

# --------------------------------------------------------------- Channel ---

# A queue between threads. capacity 0 = unbounded; capacity N makes send()
# wait while N values are queued (backpressure). Values are copied in and out,
# so sender and receiver never touch the same object.
#
#   let jobs = new sync.Channel(16)
#   jobs.send([1, "resize"])
#   let job = jobs.recv()
#   jobs.close()             # receivers drain what is left, then see "closed"
public class Channel {
  private var h: Int = 0

  init(capacity: Int = 0) {
    this.h = chan_new(capacity)
  }

  public sig handle() -> Int = this.h

  # Blocks while the channel is full. Returns false if the channel is closed.
  public sig send(value: Any) -> Bool {
    while true {
      let status = chan_send(this.h, value, SLICE_MS)
      if status == 0 { return true }
      if status == 1 { return false }
      check_cancel("send")
    }
    return false
  }

  # Never blocks. Returns false if the channel is full or closed.
  public sig try_send(value: Any) -> Bool = chan_send(this.h, value, 0) == 0

  # Blocks for the next value. Throws when the channel is closed AND empty.
  public sig recv() -> Any {
    while true {
      let packet = chan_recv(this.h, SLICE_MS)
      if packet[0] == 0 { return packet[1] }
      if packet[0] == 1 {
        throw new exception.RuntimeException("sync: channel closed")
      }
      check_cancel("recv")
    }
    return null
  }

  # Like recv() but returns `fallback` instead of throwing when closed.
  public sig recv_or(fallback: Any) -> Any {
    while true {
      let packet = chan_recv(this.h, SLICE_MS)
      if packet[0] == 0 { return packet[1] }
      if packet[0] == 1 { return fallback }
      check_cancel("recv")
    }
    return fallback
  }

  # Waits up to timeout_ms. Returns [true, value] or [false] on timeout/closed.
  public sig recv_timeout(timeout_ms: Int) -> Any[] {
    let packet = chan_recv(this.h, timeout_ms)
    if packet[0] == 0 { return [true, packet[1]] }
    return [false]
  }

  # Never blocks. Returns [true, value] or [false].
  public sig try_recv() -> Any[] {
    let packet = chan_recv(this.h, 0)
    if packet[0] == 0 { return [true, packet[1]] }
    return [false]
  }

  # Calls f(value) for every value until the channel is closed and drained.
  public sig for_each(f) -> Void {
    while true {
      let packet = chan_recv(this.h, SLICE_MS)
      if packet[0] == 0 {
        f(packet[1])
      } else if packet[0] == 1 {
        return
      } else {
        check_cancel("recv")
      }
    }
  }

  # No more values will be sent. Queued values can still be received.
  public sig close() -> Bool = chan_close(this.h)
  public sig is_closed() -> Bool = chan_is_closed(this.h)
  public sig length() -> Int = chan_len(this.h)
  # Releases the handle. Call after close() once every thread is done with it.
  public sig free() -> Bool = chan_free(this.h)
}

# ------------------------------------------------------------------ Once ---

# Runs a function exactly once, even if many threads race to call it. Late
# callers wait until the first run has finished.
public class Once {
  private var state: Atomic? = null
  private var gate: Int = 0

  init() {
    this.state = new Atomic(0)
    this.gate = thread.mutex_create()
  }

  public sig call(f) -> Void {
    if this.state.load() == 2 { return }
    thread.mutex_lock(this.gate)
    try {
      if this.state.load() == 0 {
        this.state.store(1)
        try {
          f()
        } catch (e: exception.Exception) {
          this.state.store(0)
          throw e
        }
        this.state.store(2)
      }
    } finally {
      thread.mutex_unlock(this.gate)
    }
  }

  public sig is_done() -> Bool = this.state.load() == 2
  public sig close() -> Void {
    this.state.close()
    thread.mutex_destroy(this.gate)
  }
}

# -------------------------------------------------------------- WaitGroup ---

# Wait until N pieces of work have finished.
#
#   let wg = new sync.WaitGroup()
#   wg.add(4)                       # before starting the workers
#   ...each worker calls wg.done() when finished...
#   wg.wait()
public class WaitGroup {
  private var pending: Atomic? = null
  private var gate: Int = 0
  private var changed: Int = 0

  init() {
    this.pending = new Atomic(0)
    this.gate = thread.mutex_create()
    this.changed = thread.condition_create()
  }

  public sig add(count: Int = 1) -> Void {
    if count < 0 {
      throw new exception.RuntimeException("sync.WaitGroup.add: count cannot be negative")
    }
    this.pending.add(count)
  }

  public sig done() -> Void {
    thread.mutex_lock(this.gate)
    let left = this.pending.decrement()
    if left < 0 {
      this.pending.store(0)
      thread.mutex_unlock(this.gate)
      throw new exception.RuntimeException("sync.WaitGroup: done() called more times than add()")
    }
    if left == 0 { thread.condition_notify_all(this.changed) }
    thread.mutex_unlock(this.gate)
  }

  public sig wait() -> Void {
    thread.mutex_lock(this.gate)
    while this.pending.load() > 0 {
      thread.condition_wait(this.changed, this.gate)
    }
    thread.mutex_unlock(this.gate)
  }

  public sig pending_count() -> Int = this.pending.load()
  public sig close() -> Void {
    this.pending.close()
    thread.mutex_destroy(this.gate)
    thread.condition_destroy(this.changed)
  }
}

# --------------------------------------------------------------- Barrier ---

# Makes `parties` threads wait for each other, then releases them together.
# Reusable: it resets itself for the next round.
public class Barrier {
  private var parties: Int = 0
  private var waiting: Atomic? = null
  private var round: Atomic? = null
  private var gate: Int = 0
  private var changed: Int = 0

  init(parties: Int) {
    if parties < 1 {
      throw new exception.RuntimeException("sync.Barrier: parties must be at least 1")
    }
    this.parties = parties
    this.waiting = new Atomic(0)
    this.round = new Atomic(0)
    this.gate = thread.mutex_create()
    this.changed = thread.condition_create()
  }

  # Returns true for exactly one thread per round (the last to arrive).
  public sig wait() -> Bool {
    thread.mutex_lock(this.gate)
    let my_round = this.round.load()
    let arrived = this.waiting.increment()
    if arrived == this.parties {
      this.waiting.store(0)
      this.round.increment()
      thread.condition_notify_all(this.changed)
      thread.mutex_unlock(this.gate)
      return true
    }
    while this.round.load() == my_round {
      thread.condition_wait(this.changed, this.gate)
    }
    thread.mutex_unlock(this.gate)
    return false
  }

  public sig close() -> Void {
    this.waiting.close()
    this.round.close()
    thread.mutex_destroy(this.gate)
    thread.condition_destroy(this.changed)
  }
}

# ------------------------------------------------------- parallel helpers ---

# Number of threads worth running at once on this machine.
public sig available_parallelism() -> Int {
  let n = thread.hardware_concurrency()
  return n < 1 ? 1 : n
}

# Runs function_name(item) for every item on its own thread (at most `limit`
# at a time, default: one per CPU) and returns the results IN ORDER. Every
# thread is joined before this returns, so none can outlive the call. If any
# worker fails, the rest still finish and then the first failure is thrown.
#
#   sig square(n: Int) -> Int { return n * n }
#   sync.parallel_map("square", [1, 2, 3, 4])      # [1, 4, 9, 16]
public sig parallel_map(function_name: String, items: Any[], limit: Int = 0) -> Any[] {
  let width = limit > 0 ? limit : available_parallelism()
  var results = []
  var handles = []
  var first_failure = null
  var index = 0
  var started = 0
  while index < items.length() {
    # Start up to `width` workers, then collect them before starting more.
    handles = []
    started = 0
    while started < width and index < items.length() {
      handles.push(thread.spawn(function_name, [items[index]]))
      index = index + 1
      started = started + 1
    }
    for h in handles {
      thread.join(h)
      let failure = thread.failure(h)
      if failure != null {
        if first_failure == null { first_failure = failure }
        results.push(null)
      } else {
        results.push(thread.join(h))
      }
      thread.close(h)
    }
  }
  if first_failure != null {
    throw new exception.RuntimeException("sync.parallel_map: worker failed: " + str(first_failure))
  }
  return results
}
