# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package time

#
# Clock, sleep, stopwatch and calendar helpers for Vyron. All timestamps are
# Unix epoch seconds (Int) unless a name says otherwise.
#

public native sig now() -> Int = "__vyron_builtin_now_s"
public native sig now_ms() -> Int = "__vyron_builtin_now_ms"
public native sig monotonic_ms() -> Int = "__vyron_builtin_monotonic_ms"
public native sig utc_offset() -> Int = "__vyron_builtin_utc_offset_s"
public native sig sleep_ms(milliseconds: Int) -> Void = "__vyron_builtin_system_sleep_ms"

# Sleeps for a whole number of seconds.
public sig sleep(seconds: Int) -> Void {
  sleep_ms(seconds * 1000)
}

# Pads a non-negative Int to at least `width` digits with leading zeros.
sig pad(value: Int, width: Int) -> String {
  var text = "" + value
  while len(text) < width {
    text = "0" + text
  }
  return text
}

# Floor division and modulo that are correct for negative numbers.
sig floor_div(a: Int, b: Int) -> Int {
  var q = a / b
  if a % b != 0 && ((a < 0) != (b < 0)) { q = q - 1 }
  return q
}

# A calendar date and time of day.
public class DateTime {
  public var year: Int = 1970
  public var month: Int = 1
  public var day: Int = 1
  public var hour: Int = 0
  public var minute: Int = 0
  public var second: Int = 0

  init(year: Int = 1970, month: Int = 1, day: Int = 1, hour: Int = 0, minute: Int = 0, second: Int = 0) {
    this.year = year
    this.month = month
    this.day = day
    this.hour = hour
    this.minute = minute
    this.second = second
  }

  # 2026-11-16
  sig date_string() -> String {
    return pad(this.year, 4) + "-" + pad(this.month, 2) + "-" + pad(this.day, 2)
  }

  # 14:05:09
  sig time_string() -> String {
    return pad(this.hour, 2) + ":" + pad(this.minute, 2) + ":" + pad(this.second, 2)
  }

  # 2026-11-16T14:05:09
  sig to_string() -> String {
    return this.date_string() + "T" + this.time_string()
  }

  # Seconds since the Unix epoch, interpreting this value as UTC.
  sig timestamp() -> Int {
    return from_civil(this.year, this.month, this.day) * 86400 + this.hour * 3600 + this.minute * 60 + this.second
  }

  # 0 = Sunday ... 6 = Saturday.
  sig weekday() -> Int {
    let days = from_civil(this.year, this.month, this.day)
    let w = (days + 4) % 7
    if w < 0 { return w + 7 }
    return w
  }
}

# Days since 1970-01-01 for a proleptic Gregorian date.
public sig from_civil(year: Int, month: Int, day: Int) -> Int {
  var y = year
  if month <= 2 { y = y - 1 }
  let era = floor_div(y, 400)
  let yoe = y - era * 400
  var mp = month + 9
  if month > 2 { mp = month - 3 }
  let doy = (153 * mp + 2) / 5 + day - 1
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
  return era * 146097 + doe - 719468
}

# Converts a UTC timestamp to a DateTime.
public sig to_datetime(timestamp: Int) -> DateTime {
  let days = floor_div(timestamp, 86400)
  let rest = timestamp - days * 86400
  let z = days + 719468
  let era = floor_div(z, 146097)
  let doe = z - era * 146097
  let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
  let mp = (5 * doy + 2) / 153
  let day = doy - (153 * mp + 2) / 5 + 1
  var month = mp + 3
  if mp >= 10 { month = mp - 9 }
  var year = yoe + era * 400
  if month <= 2 { year = year + 1 }
  return new DateTime(year, month, day, rest / 3600, (rest % 3600) / 60, rest % 60)
}

# Converts a UTC timestamp to local time using the current UTC offset.
public sig to_local(timestamp: Int) -> DateTime {
  return to_datetime(timestamp + utc_offset())
}

public sig is_leap_year(year: Int) -> Bool {
  return (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

public sig days_in_month(year: Int, month: Int) -> Int {
  if month == 2 {
    if is_leap_year(year) { return 29 }
    return 28
  }
  if month == 4 || month == 6 || month == 9 || month == 11 { return 30 }
  return 31
}

# Formats a duration in seconds as e.g. "1h 02m 03s".
public sig format_duration(total_seconds: Int) -> String {
  var rest = total_seconds
  var sign = ""
  if rest < 0 {
    sign = "-"
    rest = 0 - rest
  }
  let hours = rest / 3600
  let minutes = (rest % 3600) / 60
  let seconds = rest % 60
  if hours > 0 { return sign + hours + "h " + pad(minutes, 2) + "m " + pad(seconds, 2) + "s" }
  if minutes > 0 { return sign + minutes + "m " + pad(seconds, 2) + "s" }
  return sign + seconds + "s"
}

# Measures elapsed wall time with the monotonic clock.
public class Stopwatch {
  var started: Int = 0

  init() {
    this.started = monotonic_ms()
  }

  # Milliseconds since creation or the last reset.
  sig elapsed_ms() -> Int {
    return monotonic_ms() - this.started
  }

  sig reset() -> Void {
    this.started = monotonic_ms()
  }
}
