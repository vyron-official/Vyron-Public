# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package exception

"""
Exception types and reporting utilities for Vyron.

Exception stores the message, optional cause, creation-time metadata, and a
captured VM stack trace. Specialized subclasses identify common failure
categories. KeyboardInterruptException represents an unhandled Ctrl+C event
that reaches a VM safe point.
"""

# Exception handling for Vyron.
#
# Exception is the base type for runtime errors represented as objects. It
# stores a message, an optional cause, creation-time metadata, and captured
# stack frames. Specialized exception types override name() while sharing the
# same initialization and reporting implementation.
#
# Native targets below are VM-provided VNI-compatible entry points. They must
# remain package-level functions: the VM built-ins expect only their declared
# arguments and must not receive an implicit class-instance receiver.

# Private VM interfaces. These targets are implemented directly by vm.h.
private native sig _stack_trace(skip: Int) -> String = "__vyron_builtin_stack_trace"
private native sig _stack_frames(skip: Int) -> Any[] = "__vyron_builtin_stack_frames"
private native sig _stack_depth() -> Int = "__vyron_builtin_stack_depth"
private native sig _now_s() -> Int = "__vyron_builtin_now_s"
private native sig _utc_offset_s() -> Int = "__vyron_builtin_utc_offset_s"

public class Exception
    # Public exception metadata. timestamp is Unix epoch time in seconds;
    # utc_offset stores the local UTC offset captured during initialization;
    # depth records the observed VM call-stack depth. cause is usually either
    # another Exception instance or null.
    var message: String = ""
    var cause: Any = null
    var timestamp: Int = 0
    var utc_offset: Int = 0
    var depth: Int = 0

    # Cached stack trace and its first user-visible frame.
    private var trace: Any[] = []
    private var captured: Bool = false
    private var skip: Int = 1
    private var first: Int = 0

    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    # Shared constructor work used by all subclasses.
    internal sig _initialize(message: String = "", cause: Any = null) -> Void
        self.message = message
        self.cause = cause
        self.timestamp = _now_s()
        self.utc_offset = _utc_offset_s()
        self.depth = _stack_depth()
        self.trace = []
        self.captured = false
        self.skip = 1
        self.first = 0
        self.capture()

    # Name used by to_string() and diagnostics. Subclasses override it.
    sig name() -> String
        return "Exception"

    # Render the exception name and optional message on one line.
    sig to_string() -> String
        if self.message == ""
            return self.name()
        return self.name() + ": " + self.message

    # Capture frames once. The VM returns dictionaries containing function,
    # file, line, and depth. Skip the leading implementation frames so origin()
    # can return the first frame outside this exception's initialization path.
    sig capture() -> Any[]
        if self.captured == false
            self.trace = _stack_frames(self.skip)
            self.captured = true

            let own_init = "exception." + self.name() + ".init"
            let count = len(self.trace)
            var i = 0
            var scanning = true

            while scanning
                if i >= count
                    scanning = false
                else
                    let _fn = self.trace[i]["function"]
                    if _fn == "exception.Exception.capture" || _fn == "exception.Exception._initialize" || _fn == "exception.Exception.init" || _fn == own_init
                        i = i + 1
                    else
                        scanning = false

            self.first = i

        return self.trace

    # Return the VM-formatted stack trace, honoring the stored skip value.
    sig stack_trace() -> String
        return _stack_trace(self.skip)

    # Return the first user-visible stack frame, or null if none exists.
    sig origin() -> Any
        let frames = self.capture()
        if self.first >= len(frames)
            return null
        return frames[self.first]

    sig has_cause() -> Bool
        return self.cause != null

    # Follow chained causes to the deepest cause. Cause cycles are unsupported.
    sig root_cause() -> Any
        var current = self
        while current.has_cause()
            current = current.cause
        return current

    private sig print_frame(index: Int, frame: Any, origin_file: Any) -> Void
        print("  #")
        print(index)
        print("  ")
        print(frame["function"])
        print("(")
        print(frame["file"])
        print(":")
        print(frame["line"])
        print(":")
        print(frame["column"])
        print(")")
        if frame["file"] != origin_file
            print("  [external]")
        println("")

    private sig print_frames() -> Void
        let frames = self.capture()
        if self.first >= len(frames)
            println("  <no stack frames available>")
            return null

        let start = frames[self.first]
        print("  --> ")
        print(start["file"])
        print(":")
        print(start["line"])
        print(":")
        println(start["column"])
        println("")

        var i = self.first
        while i < len(frames)
            self.print_frame(i - self.first, frames[i], start["file"])
            i = i + 1

    private sig print_two_digits(value: Int) -> Void
        if value < 10
            print("0")
        print(value)

    # Print the recorded local time as HH:MM:SS.
    private sig print_clock() -> Void
        let local_seconds = self.timestamp + self.utc_offset
        let seconds = local_seconds % 60
        let minutes = (local_seconds / 60) % 60
        let hours = (local_seconds / 3600) % 24
        self.print_two_digits(hours)
        print(":")
        self.print_two_digits(minutes)
        print(":")
        self.print_two_digits(seconds)

    # Print a timezone label such as UTC, UTC+1, UTC-5, or UTC+5:30.
    private sig print_offset() -> Void
        let total_minutes = self.utc_offset / 60
        if total_minutes == 0
            print("UTC")
            return null

        var magnitude = total_minutes
        if total_minutes < 0
            print("UTC-")
            magnitude = 0 - total_minutes
        else
            print("UTC+")

        print(magnitude / 60)
        if magnitude % 60 != 0
            print(":")
            self.print_two_digits(magnitude % 60)

    # Print this exception and every linked cause with their stack frames.
    sig print_stack_trace(verbose: Bool = false) -> Void
        println(self.to_string())
        print("  time  ")
        self.print_clock()
        print(" ")
        self.print_offset()
        println("")
        self.print_frames()

        if verbose
            println("")
            print("  timestamp: ")
            print(self.timestamp)
            println(" s")
            print("  depth: ")
            println(self.depth)

        var current = self
        while current.has_cause()
            current = current.cause
            println("")
            print("Caused by: ")
            println(current.to_string())
            print("  time  ")
            current.print_clock()
            print(" ")
            current.print_offset()
            println("")
            current.print_frames()

# Specialized exception types retain their names and shared behavior.
# General runtime failure category.
public class RuntimeException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "RuntimeException"

# Raised when a subjectful when/match expression has no matching branch.
public class MatchError : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "MatchError"

# Indicates an invalid argument or argument combination.
public class ArgumentException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "ArgumentException"

# Indicates an invalid index or out-of-range access.
public class IndexException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "IndexException"

# Indicates an invalid null value or null access.
public class NullException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "NullException"

# Indicates an arithmetic failure.
public class ArithmeticException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "ArithmeticException"

# Indicates a value/type mismatch.
public class TypeException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "TypeException"

# Indicates a stack-related runtime failure.
public class StackException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "StackException"


# Raised by the VM when an unhandled terminal Ctrl+C reaches a VM safe point.
# Catching this type allows programs to perform cleanup and exit deliberately.
# Represents an unhandled Ctrl+C event delivered at a VM safe point.
public class KeyboardInterruptException : Exception
    init(message: String = "", cause: Any = null)
        self._initialize(message, cause)

    override sig name() -> String
        return "KeyboardInterruptException"
