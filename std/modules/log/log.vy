# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package log

# log - small leveled logger.
#
#   import log
#   var l = log.logger("app")                 # level INFO by default
#   l.info("started")                         # [INFO] app: started
#   l.debug("hidden")                         # below level, not printed
#   l.level = log.DEBUG
#   l.warn("careful " + str(3))
#   log.info("module-level helper")
#   var f = log.logger("svc", log.INFO, "/tmp/svc.log")   # also appends to a file

import ffi

public const DEBUG: Int = 10
public const INFO: Int = 20
public const WARN: Int = 30
public const ERROR: Int = 40
public const OFF: Int = 100

sig level_name(level: Int) -> String {
  if level <= 10 { return "DEBUG" }
  if level <= 20 { return "INFO" }
  if level <= 30 { return "WARN" }
  return "ERROR"
}

public class Logger {
  public var name: String = ""
  public var level: Int = 20
  public var path: String = ""

  init(name: String, level: Int = 20, path: String = "") {
    this.name = name
    this.level = level
    this.path = path
  }

  public sig write_line(level: Int, message: String) {
    if level < this.level { return null }
    let line = "[" + level_name(level) + "] " + this.name + ": " + message
    println(line)
    if this.path != "" {
      let handle = cffi_open_append(this.path)
      if handle != 0 { cffi_put(handle, line + "\n") }
    }
  }

  public sig debug(message: String) { this.write_line(10, message) }
  public sig info(message: String) { this.write_line(20, message) }
  public sig warn(message: String) { this.write_line(30, message) }
  public sig error(message: String) { this.write_line(40, message) }
}

sig cffi_open_append(path: String) -> Int {
  let lib = new ffi.Library(libc_path())
  return lib.bind("fopen", "ptr(cstr,cstr)").call([path, "ab"])
}

sig cffi_put(fp: Int, text: String) {
  let lib = new ffi.Library(libc_path())
  lib.bind("fputs", "i32(cstr,ptr)").call([text, fp])
  lib.bind("fclose", "i32(ptr)").call([fp])
}

sig lib_loads(name: String) -> Bool {
  var ok = false
  try {
    let l = new ffi.Library(name)
    ok = true
  } catch _ {
    ok = false
  }
  return ok
}

sig libc_path() -> String {
  if lib_loads("libc.so.6") { return "libc.so.6" }
  if lib_loads("libc.so") { return "libc.so" }
  if lib_loads("libSystem.B.dylib") { return "libSystem.B.dylib" }
  return "libc.so.6"
}

public sig logger(name: String, level: Int = 20, path: String = "") -> Logger {
  return new Logger(name, level, path)
}

public sig debug(message: String) { logger("root", 10).debug(message) }
public sig info(message: String) { logger("root").info(message) }
public sig warn(message: String) { logger("root").warn(message) }
public sig error(message: String) { logger("root").error(message) }
