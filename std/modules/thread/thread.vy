# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package thread

public native sig spawn(function_name: String, arguments: Any[]) -> Int = "__vyron_builtin_thread_spawn"
public native sig join(handle: Int) -> Any = "__vyron_builtin_thread_join"
public native sig join_for(handle: Int, timeout_ms: Int) -> Any = "__vyron_builtin_thread_join_for"
public native sig detach(handle: Int) -> Bool = "__vyron_builtin_thread_detach"
public native sig is_alive(handle: Int) -> Bool = "__vyron_builtin_thread_is_alive"
public native sig request_cancel(handle: Int) -> Bool = "__vyron_builtin_thread_cancel"
public native sig failure(handle: Int) -> Any = "__vyron_builtin_thread_failure"
public native sig close(handle: Int) -> Bool = "__vyron_builtin_thread_close"
public native sig id(handle: Int) -> Int = "__vyron_builtin_thread_id"
public native sig current_id() -> Int = "__vyron_builtin_thread_current_id"
public native sig hardware_concurrency() -> Int = "__vyron_builtin_thread_hardware_concurrency"
public native sig yield_now() -> Bool = "__vyron_builtin_thread_yield_now"
public native sig sleep_ms(milliseconds: Int) -> Bool = "__vyron_builtin_thread_sleep_ms"
public native sig cancellation_requested() -> Bool = "__vyron_builtin_thread_cancel_requested"

public native sig mutex_create() -> Int = "__vyron_builtin_thread_mutex_create"
public native sig mutex_lock(handle: Int) -> Bool = "__vyron_builtin_thread_mutex_lock"
public native sig mutex_try_lock(handle: Int) -> Bool = "__vyron_builtin_thread_mutex_try_lock"
public native sig mutex_unlock(handle: Int) -> Bool = "__vyron_builtin_thread_mutex_unlock"
public native sig mutex_destroy(handle: Int) -> Bool = "__vyron_builtin_thread_mutex_destroy"

public native sig semaphore_create(initial_permits: Int) -> Int = "__vyron_builtin_thread_semaphore_create"
public native sig semaphore_acquire(handle: Int) -> Bool = "__vyron_builtin_thread_semaphore_acquire"
public native sig semaphore_try_acquire(handle: Int) -> Bool = "__vyron_builtin_thread_semaphore_try_acquire"
public native sig semaphore_release(handle: Int, count: Int) -> Bool = "__vyron_builtin_thread_semaphore_release"
public native sig semaphore_destroy(handle: Int) -> Bool = "__vyron_builtin_thread_semaphore_destroy"

public native sig condition_create() -> Int = "__vyron_builtin_thread_condition_create"
public native sig condition_wait(handle: Int, mutex_handle: Int) -> Bool = "__vyron_builtin_thread_condition_wait"
public native sig condition_notify_one(handle: Int) -> Bool = "__vyron_builtin_thread_condition_notify_one"
public native sig condition_notify_all(handle: Int) -> Bool = "__vyron_builtin_thread_condition_notify_all"
public native sig condition_destroy(handle: Int) -> Bool = "__vyron_builtin_thread_condition_destroy"

public class Thread {
  private var handle: Int = 0

  init(function_name: String, arguments: Any[]) {
    this.handle = spawn(function_name, arguments)
  }

  public sig handle() -> Int = this.handle
  public sig id() -> Int = id(this.handle)
  public sig is_alive() -> Bool = is_alive(this.handle)

  public sig join() -> Any = join(this.handle)

  public sig join_for(timeout_ms: Int) -> Any = join_for(this.handle, timeout_ms)

  public sig request_cancel() -> Bool = request_cancel(this.handle)
  public sig failure() -> Any = failure(this.handle)

  public sig detach() -> Bool = detach(this.handle)

  public sig close() -> Bool = close(this.handle)
}

public class Mutex {
  private var handle: Int = 0

  init() {
    this.handle = mutex_create()
  }

  public sig handle() -> Int = this.handle
  public sig lock() -> Bool = mutex_lock(this.handle)
  public sig try_lock() -> Bool = mutex_try_lock(this.handle)
  public sig unlock() -> Bool = mutex_unlock(this.handle)
  public sig close() -> Bool = mutex_destroy(this.handle)
}

public class Semaphore {
  private var handle: Int = 0

  init(initial_permits: Int) {
    this.handle = semaphore_create(initial_permits)
  }

  public sig handle() -> Int = this.handle
  public sig acquire() -> Bool = semaphore_acquire(this.handle)
  public sig try_acquire() -> Bool = semaphore_try_acquire(this.handle)
  public sig release(count: Int = 1) -> Bool = semaphore_release(this.handle, count)
  public sig close() -> Bool = semaphore_destroy(this.handle)
}

public class ConditionVariable {
  private var handle: Int = 0

  init() {
    this.handle = condition_create()
  }

  public sig handle() -> Int = this.handle
  public sig wait(mutex: Mutex) -> Bool = condition_wait(this.handle, mutex.handle())
  public sig notify_one() -> Bool = condition_notify_one(this.handle)
  public sig notify_all() -> Bool = condition_notify_all(this.handle)
  public sig close() -> Bool = condition_destroy(this.handle)
}
