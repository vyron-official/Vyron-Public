# match / when tour. Run: vyron examples/match_when.vy
# Permissions: none (pure computation, touches nothing outside the VM)
enum Color { Red, Green, Blue }

class Point {
  public var x: Int = 0
  public var y: Int = 0
  init(x: Int, y: Int) { this.x = x; this.y = y }
}

sig describe(v: Any) -> String {
  return match v {
    null              -> "nothing"
    0                 -> "zero"
    1 | 2 | 3         -> "small"
    4..9              -> "single digit"
    'a'..'f'          -> "hex letter"
    is Int if v > 99  -> "big int"
    is Int            -> "int"
    is String         -> "text"
    [a, b]            -> "pair(" + str(a) + ", " + str(b) + ")"
    [head, ...tail]   -> "list of " + str(tail.length() + 1)
    []                -> "empty list"
    else              -> "something else"
  }
}

sig grade(score: Int) -> String {
  return when {
    score >= 90 => "A"      # '=>' works as well as '->'
    score >= 80 => "B"
    score >= 70 => "C"
    else        => "F"
  }
}

sig where_is(p: Point) -> String {
  return match p {
    Point(0, 0) -> "origin"
    Point(x, 0) -> "on x axis at " + str(x)
    Point(0, y) -> "on y axis at " + str(y)
    else        -> "elsewhere"
  }
}

# match used as an expression inside a loop, next to a closure that captures
# the loop variable (this used to crash the JIT).
sig squares_labelled(n: Int) -> Int {
  var i = 0
  var evens = 0
  while i < n {
    let show = () => i
    let kind = match show() % 2 { 0 -> "even"  else -> "odd" }
    if kind == "even" { evens = evens + 1 }
    i = i + 1
  }
  return evens
}

for v in [null, 0, 2, 7, 'c', 150, 42, "hi", [1, 2], [9, 8, 7], [], 3.5] {
  println(describe(v))
}
println(grade(95) + grade(85) + grade(72) + grade(10))
println(where_is(new Point(0, 0)))
println(where_is(new Point(4, 0)))
println(where_is(new Point(0, 6)))
println(where_is(new Point(1, 1)))
println(squares_labelled(1000000))
