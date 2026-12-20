# cffi

Low-level direct C ABI access through the native `cffi` VNI module and libffi. Ordinary C shared libraries can be opened without writing a custom VNI adapter, provided the call can be represented with the supported signature grammar.

## Bind and call

```vy
import cffi

let lib = cffi.open("libc.so")
let strlen = cffi.bind(lib, "strlen", "size_t(cstr)")
println(cffi.call(strlen, ["Vyron FFI"]))
cffi.unbind(strlen)
cffi.close(lib)
```

The grammar is `result(arg0,arg1,...)`. Supported types: `void`, `bool`, `i8`, `u8`, `i16`, `u16`, `i32`, `u32`, `i64`, `u64`, `f32`, `f64`, `ptr`, and `cstr`. C aliases include `int`, `long`, `ulong`, `size_t`, `ssize_t`, `uintptr_t`, `intptr_t`, `float`, `double`, and fixed-width integer names. The target platform controls C type sizes such as `long` and `size_t`.

## Memory and pointers

- `alloc(size)` returns zero-initialized owned memory. The native implementation caps one allocation at 256 MiB.
- `read(pointer, type, offset)` and `write(pointer, type, value, offset)` use byte offsets and enforce the tracked allocation bounds.
- `pointer(address, length)` wraps an existing native address as a non-owning bounded handle. `free()` releases only the wrapper, not the foreign memory.
- `free(pointer)` frees memory created by `alloc()`.
- `new_struct(layout)`, `sizeof(type)`, and `alignof(type)` expose the native module's supported C-layout helpers. For versioned structs, verify the exact target header ABI before using field offsets.

## Callbacks and boundaries

`callback(function_name, signature)` creates a callback to a Vyron function for a synchronous C call. Callback handles must not escape the call; asynchronous or retained C callbacks are not safe with the present callback lifetime contract. C variadic functions, structs passed/returned by value, C++ object ABIs and platform-specific calling conventions are not supported by the signature grammar. Some variadic APIs can be used only when every supplied argument is represented by an explicitly bound compatible call shape and the target ABI has been verified; they are not portable FFI contracts.

`cstr` arguments reject embedded NUL and are valid only for the duration of the C call. Use `ptr` plus an explicit byte length for binary buffers. CFFI pointer handles and function handles are opaque integers; never serialize them or reuse them after `free`, `unbind`, or `close`.

Always unbind functions and close libraries when finished. CFFI bypasses Vyron's high-level type safety: an incorrect C signature, invalid pointer, wrong structure layout or premature free can crash or corrupt the process.
