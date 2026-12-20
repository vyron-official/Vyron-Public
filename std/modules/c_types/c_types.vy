# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package c_types

# c_types - Python ctypes-style C types for Vyron, built on `cffi`.
#
#   import c_types
#   let n = c_types.c_int.make(42)          # like  c_int(42)
#   println(n.get())                        # like  n.value
#   println(c_types.sizeof(c_types.c_long))
#
# The numeric/pointer types below are produced by the @ctype annotation (a
# source template expanded at compile time), so adding a type is one line.

import cffi

# ---------------------------------------------------------------------------
# Type descriptors
# ---------------------------------------------------------------------------
public class CType {
  public var name: String = ""
  public var code: String = ""
  public var size: Int = 0
  public var is_signed: Bool = true
  public var is_float: Bool = false
  public var is_pointer: Bool = false
  public var is_cstr: Bool = false
  public var target: String = ""

  init(name: String, code: String, size: Int, is_signed: Bool, is_float: Bool,
       is_pointer: Bool, is_cstr: Bool) {
    this.name = name
    this.code = code
    this.size = size
    if (size == 0) {
      this.size = cffi.sizeof(code)
    }
    this.is_signed = is_signed
    this.is_float = is_float
    this.is_pointer = is_pointer
    this.is_cstr = is_cstr
  }

  public sig alignment() -> Int {
    return cffi.alignof(this.code)
  }

  # c_int.make(5) -> a value, like Python's c_int(5)
  public sig make(initial = null) -> CData {
    var data = new CData(this, 1)
    if (initial != null) {
      data.set(initial, 0)
    }
    return data
  }

  # c_int.array(4) -> zero-initialised C array, like (c_int * 4)()
  public sig array(count: Int) -> CData {
    return new CData(this, count)
  }

  public sig pointer_to() -> CType {
    var result = new CType("LP_" + this.name, "ptr", 0, false, false, true, false)
    result.target = this.name
    return result
  }
}

# A block of C memory holding `count` values of one type.
public class CData {
  public var ctype: CType
  public var count: Int = 1
  public var address: Int = 0

  init(ctype: CType, count: Int) {
    this.ctype = ctype
    this.count = count
    this.address = cffi.alloc(ctype.size * count)
  }

  public sig get(index: Int = 0) {
    this.check(index)
    return cffi.read(this.address, this.ctype.code, index * this.ctype.size)
  }

  public sig set(value, index: Int = 0) {
    this.check(index)
    cffi.write(this.address, this.ctype.code, value, index * this.ctype.size)
  }

  public sig to_list() {
    var result = []
    for i in range(this.count) {
      result.add(this.get(i))
    }
    return result
  }

  public sig free() -> Bool {
    return cffi.free(this.address)
  }

  private sig check(index: Int) {
    if (index < 0 || index >= this.count) {
      throw "C array index " + str(index) + " out of range (0.." + str(this.count - 1) + ")"
    }
  }
}

# ---------------------------------------------------------------------------
# Generated types:  @ctype(name, cffi code, size (0 = ask the platform),
#                          signed, float, pointer, cstr)
# ---------------------------------------------------------------------------
@target(any)
@retention(source)
annotation sig ctype(name: String, code: String, size: String, signed: String, flt: String, ptr: String, cstr: String) = """
public const ${name}: CType = new CType("${name}", "${code}", ${size}, ${signed}, ${flt}, ${ptr}, ${cstr})
"""

@ctype("c_bool", "bool", "1", "false", "false", "false", "false")
@ctype("c_char", "i8", "1", "true", "false", "false", "false")
@ctype("c_byte", "i8", "1", "true", "false", "false", "false")
@ctype("c_ubyte", "u8", "1", "false", "false", "false", "false")
@ctype("c_int8", "i8", "1", "true", "false", "false", "false")
@ctype("c_uint8", "u8", "1", "false", "false", "false", "false")
@ctype("c_short", "i16", "2", "true", "false", "false", "false")
@ctype("c_ushort", "u16", "2", "false", "false", "false", "false")
@ctype("c_int16", "i16", "2", "true", "false", "false", "false")
@ctype("c_uint16", "u16", "2", "false", "false", "false", "false")
@ctype("c_int", "i32", "4", "true", "false", "false", "false")
@ctype("c_uint", "u32", "4", "false", "false", "false", "false")
@ctype("c_int32", "i32", "4", "true", "false", "false", "false")
@ctype("c_uint32", "u32", "4", "false", "false", "false", "false")
@ctype("c_long", "long", "0", "true", "false", "false", "false")
@ctype("c_ulong", "ulong", "0", "false", "false", "false", "false")
@ctype("c_longlong", "i64", "8", "true", "false", "false", "false")
@ctype("c_ulonglong", "u64", "8", "false", "false", "false", "false")
@ctype("c_int64", "i64", "8", "true", "false", "false", "false")
@ctype("c_uint64", "u64", "8", "false", "false", "false", "false")
@ctype("c_size_t", "size_t", "0", "false", "false", "false", "false")
@ctype("c_ssize_t", "ssize_t", "0", "true", "false", "false", "false")
@ctype("c_float", "f32", "4", "true", "true", "false", "false")
@ctype("c_double", "f64", "8", "true", "true", "false", "false")
@ctype("c_void_p", "ptr", "0", "false", "false", "true", "false")
@ctype("c_char_p", "cstr", "0", "false", "false", "true", "true")
@generate("public const c_voidp: CType = c_void_p")
@generate("public const c_intptr: CType = c_ssize_t")
@generate("public const c_uintptr: CType = c_size_t")
private const ctypes_anchor = 0

# ---------------------------------------------------------------------------
# Functions
# ---------------------------------------------------------------------------
public sig sizeof(ctype: CType) -> Int {
  return ctype.size
}

public sig alignment(ctype: CType) -> Int {
  return ctype.alignment()
}

public sig POINTER(ctype: CType) -> CType {
  return ctype.pointer_to()
}

# byref(x) / pointer(x) / addressof(x): the value to pass for a `ptr` argument.
public sig byref(data: CData) -> Int {
  return data.address
}

public sig pointer(data: CData) -> Int {
  return data.address
}

public sig addressof(data: CData) -> Int {
  return data.address
}

# Wrap a raw address returned by C (a `ptr` result) so it can be read/written.
public sig from_address(address: Int, length: Int) -> Int {
  return cffi.pointer(address, length)
}

# Read `size` raw bytes at a handle returned by from_address / byref.
public sig bytes_at(handle: Int, size: Int) {
  var result = []
  for i in range(size) {
    result.add(cffi.read(handle, "u8", i))
  }
  return result
}

# create_string_buffer(n) -> n zeroed bytes;  create_string_buffer("text") -> NUL-terminated copy.
public sig create_string_buffer(init_) -> CData {
  if (is_string(init_)) {
    var buffer = c_char.array(len(init_) + 1)
    for i in range(len(init_)) {
      buffer.set(int(init_[i]), i)
    }
    return buffer
  }
  return c_char.array(init_)
}

# ---------------------------------------------------------------------------
# Structures:  struct_type("Point", [["x", c_int], ["y", c_int]])
# ---------------------------------------------------------------------------
public class StructType {
  public var name: String = ""
  public var field_names = []
  public var field_types = []
  public var layout: String = ""

  init(name: String, fields) {
    this.name = name
    let parts = ""
    for i in range(len(fields)) {
      let field = fields[i]
      this.field_names.add(field[0])
      this.field_types.add(field[1])
      if (i > 0) {
        parts = parts + ","
      }
      parts = parts + field[0] + ":" + field[1].code
    }
    this.layout = parts
  }

  public sig make() -> StructData {
    return new StructData(this)
  }

  public sig field_type(field: String) -> CType {
    for i in range(len(this.field_names)) {
      if (this.field_names[i] == field) {
        return this.field_types[i]
      }
    }
    throw "struct " + this.name + " has no field '" + field + "'"
  }
}

public class StructData {
  public var stype: StructType
  public var address: Int = 0

  init(stype: StructType) {
    this.stype = stype
    this.address = cffi.new_struct(stype.layout)
  }

  public sig get(field: String) {
    this.stype.field_type(field)
    return cffi.read(this.address, field, 0)
  }

  public sig set(field: String, value) {
    this.stype.field_type(field)
    cffi.write(this.address, field, value, 0)
  }

  public sig free() -> Bool {
    return cffi.free(this.address)
  }
}

public sig struct_type(name: String, fields) -> StructType {
  return new StructType(name, fields)
}

