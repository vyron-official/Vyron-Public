# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package math

import exception

#
# Numeric helpers for Vyron, written in Vyron (no native library needed).
# Integer functions return Int; transcendental functions return Float.
#

public const PI: Float = 3.141592653589793
public const TAU: Float = 6.283185307179586
public const E: Float = 2.718281828459045
public const LN2: Float = 0.6931471805599453
public const LN10: Float = 2.302585092994046
public const INF: Float = 1.0e308 * 10.0

# Absolute value of an Int || Float.
public sig abs(x) {
  if x < 0 { return 0 - x }
  return x
}

# -1, 0 || 1 depending on the sign of x.
public sig sign(x) -> Int {
  if x > 0 { return 1 }
  if x < 0 { return -1 }
  return 0
}

public sig min(a, b) {
  if b < a { return b }
  return a
}

public sig max(a, b) {
  if b > a { return b }
  return a
}

# Limits value to the inclusive range [low, high].
public sig clamp(value, low, high) {
  if low > high {
    throw new exception.ArgumentException("clamp: low must not exceed high")
  }
  if value < low { return low }
  if value > high { return high }
  return value
}

# Largest Int not greater than x.
public sig floor(x) -> Int {
  let t = int(x)
  if float(t) > float(x) { return t - 1 }
  return t
}

# Smallest Int not less than x.
public sig ceil(x) -> Int {
  let t = int(x)
  if float(t) < float(x) { return t + 1 }
  return t
}

# Integer part of x, rounding toward zero.
public sig trunc(x) -> Int {
  return int(x)
}

# Rounds half away from zero.
public sig round(x) -> Int {
  if x < 0 { return 0 - floor(0.5 - float(x)) }
  return floor(float(x) + 0.5)
}

# Fractional part of x (x - trunc(x)).
public sig frac(x) -> Float {
  return float(x) - float(int(x))
}

# Linear interpolation between a && b.
public sig lerp(a, b, t) -> Float {
  return float(a) + (float(b) - float(a)) * float(t)
}

# Integer power by squaring; negative exponents give a Float.
public sig pow(base, exponent: Int) {
  if exponent < 0 {
    return 1.0 / pow(float(base), 0 - exponent)
  }
  var result = base * 0 + 1
  var b = base
  var e = exponent
  while e > 0 {
    if e % 2 == 1 { result = result * b }
    b = b * b
    e = e / 2
  }
  return result
}

# Square root by Newton iteration.
public sig sqrt(x) -> Float {
  let v = float(x)
  if v < 0.0 {
    throw new exception.ArgumentException("sqrt: negative argument")
  }
  if v == 0.0 { return 0.0 }
  var g = v
  if g < 1.0 { g = 1.0 }
  var i = 0
  while i < 80 {
    let next = 0.5 * (g + v / g)
    if next == g { break }
    g = next
    i = i + 1
  }
  return g
}

public sig hypot(a, b) -> Float {
  return sqrt(float(a) * float(a) + float(b) * float(b))
}

# e raised to x.
public sig exp(x) -> Float {
  var v = float(x)
  var halvings = 0
  while abs(v) > 0.5 {
    v = v / 2.0
    halvings = halvings + 1
  }
  var term = 1.0
  var sum = 1.0
  var n = 1
  while n < 25 {
    term = term * v / float(n)
    sum = sum + term
    n = n + 1
  }
  while halvings > 0 {
    sum = sum * sum
    halvings = halvings - 1
  }
  return sum
}

# Natural logarithm; x must be positive.
public sig ln(x) -> Float {
  var v = float(x)
  if v <= 0.0 {
    throw new exception.ArgumentException("ln: argument must be positive")
  }
  var k = 0
  while v >= 1.5 {
    v = v / 2.0
    k = k + 1
  }
  while v < 0.75 {
    v = v * 2.0
    k = k - 1
  }
  let y = (v - 1.0) / (v + 1.0)
  let y2 = y * y
  var term = y
  var sum = 0.0
  var n = 1
  while n < 60 {
    sum = sum + term / float(n)
    term = term * y2
    n = n + 2
  }
  return 2.0 * sum + float(k) * LN2
}

public sig log10(x) -> Float {
  return ln(x) / LN10
}

public sig log2(x) -> Float {
  return ln(x) / LN2
}

# Logarithm of x in an arbitrary base.
public sig log(x, base) -> Float {
  return ln(x) / ln(base)
}

public sig radians(degrees) -> Float {
  return float(degrees) * PI / 180.0
}

public sig degrees(radians) -> Float {
  return float(radians) * 180.0 / PI
}

# Reduces an angle to [-PI, PI].
sig reduce_angle(x) -> Float {
  var a = float(x)
  if a > PI || a < 0.0 - PI {
    a = a - TAU * float(round(a / TAU))
  }
  return a
}

public sig sin(x) -> Float {
  let a = reduce_angle(x)
  let a2 = a * a
  var term = a
  var sum = a
  var n = 1
  while n < 14 {
    term = 0.0 - term * a2 / float((2 * n) * (2 * n + 1))
    sum = sum + term
    n = n + 1
  }
  return sum
}

public sig cos(x) -> Float {
  let a = reduce_angle(x)
  let a2 = a * a
  var term = 1.0
  var sum = 1.0
  var n = 1
  while n < 14 {
    term = 0.0 - term * a2 / float((2 * n - 1) * (2 * n))
    sum = sum + term
    n = n + 1
  }
  return sum
}

public sig tan(x) -> Float {
  return sin(x) / cos(x)
}

# Arc tangent in radians.
public sig atan(x) -> Float {
  var v = float(x)
  var negative = false
  if v < 0.0 {
    negative = true
    v = 0.0 - v
  }
  var invert = false
  if v > 1.0 {
    invert = true
    v = 1.0 / v
  }
  # Halve the argument twice so the series converges quickly.
  v = v / (1.0 + sqrt(1.0 + v * v))
  v = v / (1.0 + sqrt(1.0 + v * v))
  let v2 = v * v
  var term = v
  var sum = v
  var n = 1
  while n < 20 {
    term = 0.0 - term * v2
    sum = sum + term / float(2 * n + 1)
    n = n + 1
  }
  var result = 4.0 * sum
  if invert { result = PI / 2.0 - result }
  if negative { result = 0.0 - result }
  return result
}

# Angle of the point (x, y) in radians.
public sig atan2(y, x) -> Float {
  let fy = float(y)
  let fx = float(x)
  if fx > 0.0 { return atan(fy / fx) }
  if fx < 0.0 {
    if fy >= 0.0 { return atan(fy / fx) + PI }
    return atan(fy / fx) - PI
  }
  if fy > 0.0 { return PI / 2.0 }
  if fy < 0.0 { return 0.0 - PI / 2.0 }
  return 0.0
}

# Greatest common divisor (always non-negative).
public sig gcd(a: Int, b: Int) -> Int {
  var x = abs(a)
  var y = abs(b)
  while y != 0 {
    let t = x % y
    x = y
    y = t
  }
  return x
}

# Least common multiple (always non-negative).
public sig lcm(a: Int, b: Int) -> Int {
  if a == 0 || b == 0 { return 0 }
  return abs(a / gcd(a, b) * b)
}

# n! for 0 <= n <= 20 (larger values overflow a 64-bit Int).
public sig factorial(n: Int) -> Int {
  if n < 0 || n > 20 {
    throw new exception.ArgumentException("factorial: n must be in 0..20")
  }
  var result = 1
  var i = 2
  while i <= n {
    result = result * i
    i = i + 1
  }
  return result
}

# True when n is prime (trial division).
public sig is_prime(n: Int) -> Bool {
  if n < 2 { return false }
  if n < 4 { return true }
  if n % 2 == 0 { return false }
  var i = 3
  while i * i <= n {
    if n % i == 0 { return false }
    i = i + 2
  }
  return true
}

# Remainder with the sign of the divisor (like Python's %).
public sig modulo(a: Int, b: Int) -> Int {
  if b == 0 {
    throw new exception.ArithmeticException("modulo by zero")
  }
  let r = a % b
  if r != 0 && ((r < 0) != (b < 0)) { return r + b }
  return r
}
