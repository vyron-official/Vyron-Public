# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package string

#
# String wrapper and text-processing API for Vyron.
#
# Str wraps a primitive String and delegates native operations through libstring
# and the Vyron Native Interface. Methods return primitive Vyron values rather
# than Str instances. Lengths and offsets count characters (code points); case rules are ASCII
# case/predicate rules; UTF-8 handling is limited to the behavior documented
# for individual decomposition helpers.
#

# String handling for Vyron.
#
# Str is the standard wrapper used when a method or field is accessed on a
# primitive String. It exposes inspection, case conversion, trimming,
# searching, transformation, slicing, comparison, numeric parsing, and
# string-to-array operations.
#
# String processing is implemented by libstring through the Vyron Native
# Interface (VNI). Public Str methods provide the language-facing API, while
# private package-level native functions delegate the actual operations to
# the existing C implementation. They receive `self.value` explicitly so
# the VNI functions never receive an implicit class-instance receiver.
#
# The VM initializes value when it wraps a primitive string. User code can
# also create a wrapper explicitly with new Str(value). Methods return plain
# Vyron values rather than Str instances, so expressions such as
# " abc ".trim().upper() continue to produce primitive String values.
#
# String semantics follow the current libstring implementation:
# - Lengths, indexes, and offsets are measured in characters (code points).
# - Case conversion and character predicates are ASCII-only.
# - reverse(), chars(), and split("") walk UTF-8-shaped sequences; they do
# not perform Unicode normalization or grapheme-cluster segmentation.
# - to_int() supports bases from 2 through 36 and reports invalid or
# out-of-range input through the native error mechanism.
# - join() supports String, Char, and Int elements.
# - Native implementation limits and argument validation remain in force.
#
# Native target strings such as "string.upper" are part of the VNI contract.
# They match the existing registrations in string_native.c exactly.
# Private module-scope VNI entry points.
#
# The VNI String implementation consumes explicit arguments; it does not
# receive a Vyron class receiver. Keeping these declarations at package scope
# prevents an implicit Str instance _from being passed as argument zero.
# The first `value` argument is the primitive String and matches the C
# registration arity in string_native.c. Native target identifiers are kept
# unchanged to match the VM's existing string-module registrations.
private native sig __len(value: String) -> Int = "string.len"
private native sig __is_empty(value: String) -> Bool = "string.is_empty"
private native sig __is_blank(value: String) -> Bool = "string.is_blank"
private native sig __upper(value: String) -> String = "string.upper"
private native sig __lower(value: String) -> String = "string.lower"
private native sig __swapcase(value: String) -> String = "string.swapcase"
private native sig __capitalize(value: String) -> String = "string.capitalize"
private native sig __title(value: String) -> String = "string.title"
private native sig __trim(value: String) -> String = "string.trim"
private native sig __ltrim(value: String) -> String = "string.ltrim"
private native sig __rtrim(value: String) -> String = "string.rtrim"
private native sig __contains(value: String, part: String) -> Bool = "string.contains"
private native sig __starts_with(value: String, part: String) -> Bool = "string.starts_with"
private native sig __ends_with(value: String, part: String) -> Bool = "string.ends_with"
private native sig __index_of(value: String, part: String, _from: Int) -> Int = "string.index_of"
private native sig __last_index_of(value: String, part: String) -> Int = "string.last_index_of"
private native sig __count(value: String, part: String) -> Int = "string.count"
private native sig __replace(value: String, _from: String, to: String) -> String = "string.replace"
private native sig __replace_first(value: String, _from: String, to: String) -> String = "string.replace_first"
private native sig __repeat(value: String, n: Int) -> String = "string.repeat"
private native sig __concat(value: String, other: String) -> String = "string.concat"
private native sig __reverse(value: String) -> String = "string.reverse"
private native sig __pad_left(value: String, width: Int, fill: String) -> String = "string.pad_left"
private native sig __pad_right(value: String, width: Int, fill: String) -> String = "string.pad_right"
private native sig __center(value: String, width: Int, fill: String) -> String = "string.center"
private native sig __remove_prefix(value: String, part: String) -> String = "string.remove_prefix"
private native sig __remove_suffix(value: String, part: String) -> String = "string.remove_suffix"
private native sig __substring(value: String, start: Int, length: Int) -> String = "string.substring"
private native sig __slice(value: String, begin: Int, end: Int) -> String = "string.slice"
private native sig __char_at(value: String, index: Int) -> Any = "string.char_at"
private native sig __is_digit(value: String) -> Bool = "string.is_digit"
private native sig __is_alpha(value: String) -> Bool = "string.is_alpha"
private native sig __is_alnum(value: String) -> Bool = "string.is_alnum"
private native sig __is_space(value: String) -> Bool = "string.is_space"
private native sig __is_upper(value: String) -> Bool = "string.is_upper"
private native sig __is_lower(value: String) -> Bool = "string.is_lower"
private native sig __equals(value: String, other: String) -> Bool = "string.equals"
private native sig __equals_ignore_case(value: String, other: String) -> Bool = "string.equals_ignore_case"
private native sig __compare(value: String, other: String) -> Int = "string.compare"
private native sig __hash(value: String) -> Int = "string.hash"
private native sig __to_int(value: String, base: Int) -> Int = "string.to_int"
private native sig __to_float(value: String) -> Float = "string.to_float"
private native sig __split(value: String, sep: String) -> Any[] = "string.split"
private native sig __lines(value: String) -> Any[] = "string.lines"
private native sig __chars(value: String) -> Any[] = "string.chars"
private native sig __join(value: String, items: Any[]) -> String = "string.join"

# Wrapper for primitive String values; its value field is maintained by the VM wrapper contract.
class Str
    
    # Wrapped text.
    #
    # The VM uses this field when it creates a wrapper for a primitive String.
    # Its name must remain synchronized with STRING_WRAPPER_VALUE_FIELD in the
    # VM. The constructor initializes the same field for explicit wrappers.
    internal let value: String = ""

    # Creates a wrapper around the supplied value. Conversion happens once,
    # and the stored field remains a primitive String for native operations.
    init(value: Any)
        self.value = str(value)

    # Information and conversion.
    #
    # length(), len(), and size() are equivalent aliases. is_empty() and
    # empty() test for a zero-length string; is_blank() tests whether all
    # bytes are classified as whitespace by libstring. to_string() returns
    # the primitive text stored by the wrapper.
    sig length() -> Int
        return __len(self.value)

    sig len() -> Int
        return __len(self.value)

    sig size() -> Int
        return __len(self.value)

    sig is_empty() -> Bool
        return __is_empty(self.value)

    sig empty() -> Bool
        return __is_empty(self.value)

    sig is_blank() -> Bool
        return __is_blank(self.value)

    sig to_string() -> String
        return self.value

    sig hash() -> Int
        return __hash(self.value)

    # Case conversion.
    #
    # The aliases uppercase() and lowercase() are retained for readability
    # and compatibility. Character conversion follows libstring's
    # ASCII-only rules; non-ASCII UTF-8 bytes pass through unchanged.
    sig upper() -> String
        return __upper(self.value)

    sig uppercase() -> String
        return __upper(self.value)

    sig lower() -> String
        return __lower(self.value)

    sig lowercase() -> String
        return __lower(self.value)

    sig swapcase() -> String
        return __swapcase(self.value)

    sig capitalize() -> String
        return __capitalize(self.value)

    sig title() -> String
        return __title(self.value)

    # Trimming and prefix/suffix removal.
    #
    # trim() and strip() remove surrounding whitespace. lstrip()/trim_start()
    # remove leading whitespace, while rstrip()/trim_end() remove trailing
    # whitespace. Prefix and suffix removal only remove the requested text
    # when it is present.
    sig trim() -> String
        return __trim(self.value)

    sig strip() -> String
        return __trim(self.value)

    sig lstrip() -> String
        return __ltrim(self.value)

    sig trim_start() -> String
        return __ltrim(self.value)

    sig rstrip() -> String
        return __rtrim(self.value)

    sig trim_end() -> String
        return __rtrim(self.value)

    sig remove_prefix(part: String) -> String
        return __remove_prefix(self.value, part)

    sig remove_suffix(part: String) -> String
        return __remove_suffix(self.value, part)

    # Searching.
    #
    # contains()/includes() test for a substring. starts_with()/startswith()
    # and ends_with()/endswith() test boundaries. index_of()/find() search
    # _from a character offset and return -1 if no match is found. last_index_of()
    # searches backward, and count() reports non-overlapping occurrences.
    sig contains(part: String) -> Bool
        return __contains(self.value, part)

    sig includes(part: String) -> Bool
        return __contains(self.value, part)

    sig starts_with(part: String) -> Bool
        return __starts_with(self.value, part)

    sig startswith(part: String) -> Bool
        return __starts_with(self.value, part)

    sig ends_with(part: String) -> Bool
        return __ends_with(self.value, part)

    sig endswith(part: String) -> Bool
        return __ends_with(self.value, part)

    sig index_of(part: String, _from: Int = 0) -> Int
        return __index_of(self.value, part, _from)

    sig find(part: String, _from: Int = 0) -> Int
        return __index_of(self.value, part, _from)

    sig last_index_of(part: String) -> Int
        return __last_index_of(self.value, part)

    sig count(part: String) -> Int
        return __count(self.value, part)

    # String construction and transformation.
    #
    # These operations return new primitive strings. They do not mutate
    # self.value, so the original wrapped text remains unchanged.
    sig replace(_from: String, to: String) -> String
        return __replace(self.value, _from, to)

    sig replace_first(_from: String, to: String) -> String
        return __replace_first(self.value, _from, to)

    sig repeat(n: Int) -> String
        return __repeat(self.value, n)

    sig concat(other: String) -> String
        return __concat(self.value, other)

    sig append(other: String) -> String
        return __concat(self.value, other)

    sig reverse() -> String
        return __reverse(self.value)

    sig pad_left(width: Int, fill: String = " ") -> String
        return __pad_left(self.value, width, fill)

    sig pad_right(width: Int, fill: String = " ") -> String
        return __pad_right(self.value, width, fill)

    sig center(width: Int, fill: String = " ") -> String
        return __center(self.value, width, fill)

    # Slicing and character access.
    #
    # substring(start, length) extracts at most the requested number of characters;
    # a negative length means through the end. slice(begin, end) uses an
    # exclusive ending index. Omitting end selects the full remaining range.
    # char_at() returns the character at a character index: a Char for ASCII,
    # otherwise a one-character String.
    sig substring(start: Int, length: Int = -1) -> String
        return __substring(self.value, start, length)

    sig slice(begin: Int, end: Any = null) -> String
        if end == null
            return __slice(self.value, begin, self.length())

        return __slice(self.value, begin, end)

    # "{} + {}".format(1, 2) -> "1 + 2"; "{1}{0}" selects by index; "{{" and "}}" escape.
    sig format(...args) -> String
        let text = self.value
        let size = len(text)
        var out = ""
        var i = 0
        var next = 0
        while i < size
            let c = text[i]
            if c == '{' && i + 1 < size && text[i + 1] == '{'
                out = out + "{"
                i = i + 2
            else if c == '}' && i + 1 < size && text[i + 1] == '}'
                out = out + "}"
                i = i + 2
            else if c == '{'
                var j = i + 1
                var digits = ""
                while j < size && text[j] != '}'
                    digits = digits + text[j]
                    j = j + 1
                if j >= size
                    out = out + "{"
                    i = i + 1
                else
                    var index = next
                    if digits != ""
                        index = int(digits)
                    else
                        next = next + 1
                    if index < 0 || index >= len(args)
                        out = out + "{" + digits + "}"
                    else
                        out = out + str(args[index])
                    i = j + 1
            else
                out = out + c
                i = i + 1
        return out

    sig char_at(index: Int) -> Any
        return __char_at(self.value, index)

    # Character predicates.
    #
    # These predicates use libstring's ASCII classification rules. Empty
    # strings do not satisfy the all-character predicates.
    sig is_digit() -> Bool
        return __is_digit(self.value)

    sig is_alpha() -> Bool
        return __is_alpha(self.value)

    sig is_alnum() -> Bool
        return __is_alnum(self.value)

    sig is_space() -> Bool
        return __is_space(self.value)

    sig is_upper() -> Bool
        return __is_upper(self.value)

    sig is_lower() -> Bool
        return __is_lower(self.value)

    # Comparison.
    #
    # equals() compares strings exactly. equals_ignore_case() ignores ASCII
    # letter case. compare() returns a negative, zero, or positive result
    # according to the native bytewise lexicographic comparison.
    sig equals(other: String) -> Bool
        return __equals(self.value, other)

    sig equals_ignore_case(other: String) -> Bool
        return __equals_ignore_case(self.value, other)

    sig compare(other: String) -> Int
        return __compare(self.value, other)

    # Numeric parsing.
    #
    # to_int() parses an integer in the requested base, _from 2 through 36.
    # to_float() parses a floating-point value. Invalid text and out-of-range
    # numbers are reported by the native implementation.
    sig to_int(base: Int = 10) -> Int
        return __to_int(self.value, base)

    sig to_float() -> Float
        return __to_float(self.value)

    # String decomposition and joining.
    #
    # split() separates the text using sep. lines() returns lines,
    # chars() returns UTF-8-shaped character sequences, and join() combines
    # supported values using this string as the separator.
    sig split(sep: String = "") -> Any[]
        return __split(self.value, sep)

    sig lines() -> Any[]
        return __lines(self.value)

    sig chars() -> Any[]
        return __chars(self.value)

    sig join(items: Any[]) -> String
        return __join(self.value, items)

    # Compact predicates and fallback helpers.
    #
    # These methods are pure Vyron wrappers over the core operations, so they
    # do not add native registrations or duplicate native implementations.
    # default_if_empty() checks only length; default_if_blank() also checks
    # ASCII whitespace according to is_blank().
    sig is_not_empty() -> Bool
        return self.length() > 0

    sig is_not_blank() -> Bool
        if self.is_blank()
            return false
        return true

    sig default_if_empty(fallback: String) -> String
        if self.is_empty()
            return fallback
        return self.value

    sig default_if_blank(fallback: String) -> String
        if self.is_blank()
            return fallback
        return self.value

    # Byte-range helpers.
    #
    # take(n)/left(n) return the first n characters; drop(n) removes the first n
    # characters; right(n) returns the last n characters. Counts are clamped so these
    # helpers are safe for negative counts and counts larger than the string.
    sig take(count: Int) -> String
        if count <= 0
            return ""
        if count >= self.length()
            return self.value
        return self.slice(0, count)

    sig left(count: Int) -> String
        return self.take(count)

    sig drop(count: Int) -> String
        if count <= 0
            return self.value
        if count >= self.length()
            return ""
        return self.slice(count, self.length())

    sig right(count: Int) -> String
        if count <= 0
            return ""
        if count >= self.length()
            return self.value
        return self.slice(self.length() - count, self.length())

    # Delimiter extraction.
    #
    # before() and after() use the first delimiter occurrence; before_last()
    # and after_last() use the final occurrence. A missing delimiter returns
    # the original string for before*() and an empty string for after*().
    sig before(delimiter: String) -> String
        if self.index_of(delimiter) < 0
            return self.value
        return self.slice(0, self.index_of(delimiter))

    sig after(delimiter: String) -> String
        if self.index_of(delimiter) < 0
            return ""
        return self.slice(self.index_of(delimiter) + delimiter.length(), self.length())

    sig before_last(delimiter: String) -> String
        if self.last_index_of(delimiter) < 0
            return self.value
        return self.slice(0, self.last_index_of(delimiter))

    sig after_last(delimiter: String) -> String
        if self.last_index_of(delimiter) < 0
            return ""
        return self.slice(self.last_index_of(delimiter) + delimiter.length(), self.length())

    # Concise transformation helpers.
    #
    # remove() removes every occurrence of the supplied text. ensure_prefix()
    # and ensure_suffix() are idempotent: applying them repeatedly does not
    # duplicate a prefix or suffix that is already present. wrap() surrounds
    # the current value without interpreting or escaping either edge.
    sig remove(part: String) -> String
        return __replace(self.value, part, "")

    sig ensure_prefix(prefix: String) -> String
        if self.starts_with(prefix)
            return self.value
        return prefix.concat(self.value)

    sig ensure_suffix(suffix: String) -> String
        if self.ends_with(suffix)
            return self.value
        return self.value.concat(suffix)

    sig wrap(prefix: String, suffix: String) -> String
        return prefix.concat(self.value).concat(suffix)

    # truncate(max_length, suffix) ensures the result is no longer than the
    # requested character count. The default ASCII suffix is "...". If the suffix
    # itself is longer than the limit, it is shortened to fit. This operation
    # follows Vyron's byte-indexing model, not grapheme-cluster boundaries.
    sig truncate(max_length: Int, suffix: String = "...") -> String
        if max_length < 0
            return self.value
        if self.length() <= max_length
            return self.value
        if max_length == 0
            return ""
        if suffix.length() >= max_length
            return __slice(suffix, 0, max_length)
        return __slice(self.value, 0, max_length - suffix.length()).concat(suffix)

    sig split_lines() -> Any[]
        return __lines(self.value)
