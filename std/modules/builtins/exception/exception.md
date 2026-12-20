# Exception Module

The `exception` module provides exception types and utilities for describing runtime failures, inspecting stack traces, and reporting chained causes.

## Overview

`Exception` is the base class for Vyron exception objects. It stores an error message, an optional cause, and information about when and where the exception was created. Specialized exception classes identify common categories of runtime failures while retaining the same reporting and inspection methods.

## Creating exceptions

The base exception accepts an optional message and an optional cause:

```vyron
var error = new exception.Exception("Something went wrong")

var root = new exception.Exception("Database unavailable")
var caused = new exception.RuntimeException("Could not load user", root)
```

Both constructor arguments are optional. An exception created without arguments has an empty message and no cause.

All specialized exception classes accept the same constructor arguments:

```vyron
var error = new exception.ArgumentException("Invalid page size")
var caused = new exception.TypeException("Expected String", root)
```

## Exception types

| Type | Description |
|---|---|
| `Exception` | General base exception. |
| `RuntimeException` | General runtime failure. |
| `ArgumentException` | An invalid argument or combination of arguments. |
| `IndexException` | An invalid or out-of-range index. |
| `NullException` | An invalid null value or null access. |
| `ArithmeticException` | An arithmetic failure. |
| `TypeException` | A value or type mismatch. |
| `StackException` | A stack-related runtime failure. |
| `KeyboardInterruptException` | An unhandled terminal Ctrl+C interruption delivered by the runtime. |

Each type provides a `name()` method that returns its exception type name. All specialized types inherit the public fields and methods of `Exception`.

## Public fields

| Field | Type | Description |
|---|---|---|
| `message` | `String` | The exception message. It can be read or updated. |
| `cause` | `Any` | The underlying cause, normally another exception object or `null`. |
| `timestamp` | `Int` | Unix timestamp, in seconds, recorded when the exception is created. |
| `utc_offset` | `Int` | Local UTC offset, in seconds, recorded when the exception is created. |
| `depth` | `Int` | Stack depth recorded when the exception is created. |

The timestamp and UTC offset describe the time at which the exception was created; they do not update later.

## Public methods

| Method | Returns | Description |
|---|---|---|
| `name()` | `String` | Returns the exception type name. Specialized exception classes return their own names. |
| `to_string()` | `String` | Returns the exception name, followed by `: ` and the message when the message is not empty. |
| `capture()` | `Any[]` | Returns the captured stack frames. The first call captures the frames; subsequent calls return the stored capture. |
| `stack_trace()` | `String` | Returns a formatted stack trace as a string. |
| `origin()` | `Any` | Returns the first visible stack frame, or `null` when no frame is available. |
| `has_cause()` | `Bool` | Reports whether a cause is present. |
| `root_cause()` | `Any` | Follows the cause chain and returns its deepest cause. Returns the exception itself when it has no cause. |
| `print_stack_trace(verbose = false)` | `Void` | Prints the exception, its creation time, source frames, and any chained causes. Verbose mode also prints the timestamp and recorded stack depth. |

### Stack-frame values

`capture()` returns an array of frame values. A frame provides the following information:

| Key | Description |
|---|---|
| `function` | Function associated with the frame. |
| `file` | Source file associated with the frame. |
| `line` | Source line associated with the frame. |
| `depth` | Recorded stack depth for the frame, when available. |

`origin()` returns the first visible frame in this format. Check for `null` before reading frame fields.

## Chained causes

An exception can retain another exception as its cause. This allows callers to add context without discarding the original failure.

```vyron
var root = new exception.Exception("Connection refused")
var middle = new exception.RuntimeException("Service request failed", root)
var outer = new exception.ArgumentException("Unable to complete operation", middle)

println(outer.has_cause())              # true
println(outer.root_cause().to_string()) # Exception: Connection refused
outer.print_stack_trace()
```

`print_stack_trace()` reports each exception in the chain, including its message and stack frames. Cause chains should be acyclic; cyclic causes are not supported.

## Inspecting an exception

```vyron
var error = new exception.TypeException("Expected Int, received String")

println(error.name())         # TypeException
println(error.to_string())    # TypeException: Expected Int, received String
println(error.message)
println(error.timestamp)
println(error.utc_offset)
println(error.depth)

var frames = error.capture()
var location = error.origin()

if location != null
    println(location["function"])
    println(location["file"])
    println(location["line"])

println(error.stack_trace())
```

## Printing stack traces

Use `print_stack_trace()` for a readable report:

```vyron
var error = new exception.RuntimeException("Could not read configuration")
error.print_stack_trace()
```

Enable verbose output to include additional creation metadata:

```vyron
error.print_stack_trace(true)
```

The report includes the exception name and message, local creation time and UTC offset, the first visible source location, and available stack frames. When causes are present, their reports follow the original exception.

## Keyboard interrupts

`KeyboardInterruptException` represents an unhandled terminal Ctrl+C interruption delivered by the runtime at a safe point. Programs can handle this exception type to perform cleanup before exiting:

```vyron
var interrupted = new exception.KeyboardInterruptException("Execution interrupted")
println(interrupted.name())
```

## Verification

The Exception API test suite was run against Vyron on Termux. The recorded run completed with:

| Result | Count |
|---|---:|
| Passed | 65 |
| Failed | 0 |

The test run covered base and specialized exception construction, default and explicit messages, causes and root-cause traversal, stack capture and caching, origin frame data, stack-trace retrieval, and normal, verbose, and chained-cause reporting.

**Test result: ALL EXCEPTION API TESTS PASSED.**

The Exception module is well-tested and production-ready for its documented API, based on this successful 65-check test run.
