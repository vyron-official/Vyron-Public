# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package process

import System

public native sig id() -> Int = "__vyron_builtin_process_id"
public native sig parent_id() -> Int = "__vyron_builtin_process_parent_id"
public native sig executable() -> String = "__vyron_builtin_process_executable"
public native sig arguments() -> String[] = "__vyron_builtin_process_arguments"

public native sig spawn(program: String, arguments: String[]) -> Int = "__vyron_builtin_process_spawn"
public native sig run(program: String, arguments: String[]) -> Int = "__vyron_builtin_process_run"

# Run a child with captured stdout/stderr and optional stdin. The returned Dict
# contains returncode, stdout, stderr, and timed_out. timeout_ms == 0 disables
# the timeout; a timed-out child is killed and reaped before this returns.
public native sig run_capture(program: String, arguments: String[], input: String = "", timeout_ms: Int = 0) -> Any = "__vyron_builtin_process_run_capture"

# Alias matching the common subprocess capture workflow.
public sig capture_output(program: String, arguments: String[], input: String = "", timeout_ms: Int = 0) -> Any {
  return run_capture(program, arguments, input, timeout_ms)
}

public native sig wait(pid: Int) -> Int = "__vyron_builtin_process_wait"
public native sig try_wait(pid: Int) -> Any = "__vyron_builtin_process_try_wait"
public native sig is_running(pid: Int) -> Bool = "__vyron_builtin_process_is_running"
public native sig send_signal(pid: Int, signal_number: Int) -> Bool = "__vyron_builtin_process_signal"
public native sig terminate(pid: Int) -> Bool = "__vyron_builtin_process_terminate"
public native sig kill_process(pid: Int) -> Bool = "__vyron_builtin_process_kill"

public native sig list() -> Int[] = "__vyron_builtin_process_list"
public native sig name(pid: Int) -> Any = "__vyron_builtin_process_name"
public native sig state(pid: Int) -> Any = "__vyron_builtin_process_state"
public native sig memory_bytes(pid: Int) -> Any = "__vyron_builtin_process_memory_bytes"

public class Process {
  private var pid: Int = 0
  private var wait_complete: Bool = false
  private var cached_exit_code: Any = 0

  init(program: String, arguments: String[]) {
    this.pid = spawn(program, arguments)
  }

  public sig id() -> Int = this.pid
  public sig is_running() -> Bool {
    if this.wait_complete == true {
      return false
    }
    return is_running(this.pid)
  }

  public sig wait() -> Any {
    if this.wait_complete == false {
      this.cached_exit_code = wait(this.pid)
      this.wait_complete = true
    }
    return this.cached_exit_code
  }

  public sig try_wait() -> Any {
    if this.wait_complete == true {
      return this.cached_exit_code
    }

    var result: Any = try_wait(this.pid)
    if result != null {
      this.cached_exit_code = result
      this.wait_complete = true
    }
    return result
  }

  # Python Popen.poll()-style non-blocking status query.
  public sig poll() -> Any = this.try_wait()

  # Returns the exit code when the child exits, or null on timeout.
  public sig wait_for(timeout_ms: Int) -> Any {
    if timeout_ms < 0 {
      return null
    }
    let started = System.monotonic_ms()
    while true {
      let result = this.try_wait()
      if result != null {
        return result
      }
      if System.monotonic_ms() - started >= timeout_ms {
        return null
      }
      System.sleep_ms(5)
    }
    return null
  }

  # Graceful termination first; force-kill only if the grace period expires.
  public sig terminate_and_wait(grace_ms: Int = 1000) -> Any {
    if this.wait_complete == true {
      return this.cached_exit_code
    }
    this.terminate()
    let result = this.wait_for(grace_ms)
    if result == null {
      this.kill()
      return this.wait()
    }
    return result
  }

  public sig send_signal(signal_number: Int) -> Bool {
    if this.wait_complete == true {
      return false
    }
    return send_signal(this.pid, signal_number)
  }

  public sig terminate() -> Bool {
    if this.wait_complete == true {
      return false
    }
    return terminate(this.pid)
  }

  public sig kill() -> Bool {
    if this.wait_complete == true {
      return false
    }
    return kill_process(this.pid)
  }

  public sig has_exited() -> Bool {
    if this.wait_complete == true {
      return true
    }
    return this.try_wait() != null
  }
}

public class ProcessInfo {
  private var pid: Int = 0

  init(pid: Int) {
    this.pid = pid
  }

  public sig id() -> Int = this.pid
  public sig name() -> Any = name(this.pid)
  public sig state() -> Any = state(this.pid)
  public sig memory_bytes() -> Any = memory_bytes(this.pid)
  public sig is_running() -> Bool = is_running(this.pid)
}

