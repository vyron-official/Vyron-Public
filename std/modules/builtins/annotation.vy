# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

# Built-in compile-time annotations.
# The compiler loads this file before lexing/parsing consumer source.
# @compile_error and @warn/@warning diagnose the annotation application itself;
# they do not wait for the annotated declaration to be called.
# Source templates are expanded and reparsed by the ordinary Vyron frontend.

@target(any)
@retention(source)
public annotation sig deprecated(message: String = "this declaration is deprecated") = ""

@target(any)
@retention(source)
@severity(warning)
public annotation sig warn(message: String = "warning requested by annotation") = ""

# Compatibility spelling retained for existing Vyron code.
@target(any)
@retention(source)
@severity(warning)
public annotation sig warning(message: String = "warning requested by annotation") = ""

@target(any)
@retention(source)
@severity(error)
public annotation sig compile_error(message: String = "compilation rejected by annotation") = ""

@target(any)
@retention(source)
@severity(warning)
public annotation sig experimental(message: String = "this declaration is experimental") = ""

# Small source-template annotations. Generated text is reparsed by the normal
# Vyron frontend; arguments are compile-time strings, not executable code.
@target(any)
@retention(source)
public annotation sig generate(source: String) = "${source}"

@target(any)
@retention(source)
public annotation sig generate_function(name: String, body: String = "", type: String = "Void") = """
sig ${name}() -> ${type} {
  ${body}
}
"""

@target(any)
@retention(source)
public annotation sig generate_constant(name: String, type: String, value: String) = """
const ${name}: ${type} = ${value}
"""

@target(any)
@retention(source)
public annotation sig generate_variable(name: String, type: String, value: String) = """
var ${name}: ${type} = ${value}
"""


# ---------------------------------------------------------------------------
# Runtime-hook annotations.
#
# @on(call)  runs the template at the start of every call to the annotated
#            function.
# @on(exit)  runs it when the annotated function returns (via `defer`).
# @on(use)   runs it before every statement that reads or writes the annotated
#            variable; @on(read) / @on(write) narrow that to one direction.
#
# Templates are Vyron statements. Besides the parameters, these placeholders
# are available: ${target} (declaration name), ${kind}, ${trigger} and
# ${access} (call, exit, read or write). String arguments are escaped
# automatically when they are placed inside a "..." literal.
# ---------------------------------------------------------------------------
@target(function)
@retention(source)
@on(call)
public annotation sig trace(label: String = "") = "println(\"[trace] call ${target} ${label}\")"

@target(function)
@retention(source)
@on(exit)
public annotation sig trace_exit(label: String = "") = "println(\"[trace] exit ${target} ${label}\")"

@target(function)
@retention(source)
@on(call)
public annotation sig on_call(code: String) = "${code}"

@target(function)
@retention(source)
@on(exit)
public annotation sig on_exit(code: String) = "${code}"

@target(variable)
@retention(source)
@on(use)
public annotation sig watch(label: String = "") = "println(\"[watch] ${access} ${target} ${label}\")"

@target(variable)
@retention(source)
@on(read)
public annotation sig watch_read(label: String = "") = "println(\"[watch] read ${target} ${label}\")"

@target(variable)
@retention(source)
@on(write)
public annotation sig watch_write(label: String = "") = "println(\"[watch] write ${target} ${label}\")"

@target(variable)
@retention(source)
@on(use)
public annotation sig on_use(code: String) = "${code}"

@target(variable)
@retention(source)
@on(read)
public annotation sig on_read(code: String) = "${code}"

@target(variable)
@retention(source)
@on(write)
public annotation sig on_write(code: String) = "${code}"

