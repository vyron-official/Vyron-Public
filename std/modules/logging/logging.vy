# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package logging
import exception

import System

public const TRACE: Int = 0
public const DEBUG: Int = 10
public const INFO: Int = 20
public const WARN: Int = 30
public const ERROR: Int = 40
public const FATAL: Int = 50

public class Logger {
  private var logger_name: String = "root"
  private var minimum_level: Int = INFO
  private var include_timestamp: Bool = true

  init(name: String = "root", level: Int = INFO, timestamp: Bool = true) {
    this.logger_name = name
    this.minimum_level = level
    this.include_timestamp = timestamp
  }

  public sig name() -> String { return this.logger_name }
  public sig set_level(level: Int) -> Void {
    if level < TRACE || level > FATAL { throw new exception.ArgumentException("invalid logging level")}
    this.minimum_level = level
  }
  public sig level() -> Int { return this.minimum_level }
  public sig enabled(level: Int) -> Bool { return level >= this.minimum_level }

  public sig log(level: Int, message: Any) -> Void {
    if this.enabled(level) == false { return null }
    var prefix = "[" + level_name(level) + "]"
    if this.include_timestamp { prefix = "[" + str(System.now_s()) + "]" + prefix }
    if this.logger_name != "" { prefix = prefix + "[" + this.logger_name + "]" }
    if level >= ERROR { println(prefix + " " + str(message)) }
    else { println(prefix + " " + str(message)) }
  }

  public sig trace(message: Any) -> Void { this.log(TRACE, message) }
  public sig debug(message: Any) -> Void { this.log(DEBUG, message) }
  public sig info(message: Any) -> Void { this.log(INFO, message) }
  public sig warn(message: Any) -> Void { this.log(WARN, message) }
  public sig error(message: Any) -> Void { this.log(ERROR, message) }
  public sig fatal(message: Any) -> Void { this.log(FATAL, message) }
}

public sig level_name(level: Int) -> String {
  if level >= FATAL { return "FATAL" }
  if level >= ERROR { return "ERROR" }
  if level >= WARN { return "WARN" }
  if level >= INFO { return "INFO" }
  if level >= DEBUG { return "DEBUG" }
  return "TRACE"
}

public sig get_logger(name: String = "root", level: Int = INFO) -> Logger {
  return new Logger(name, level)
}
