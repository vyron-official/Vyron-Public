# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package util

from exception import TypeException

public sig try_cast(value: Any, target_type: String) {
    try {
        return cast(value, target_type)
    } catch _ {
        return null
    }
}

public sig all_number_type(values: Any[], only: String = "Any") {
    let valid_types = ["Int", "Float", "BigInt", "BigFloat"]
    let target = only.capitalize()

    if target != "Any" && !valid_types.contains(target) {
        return false
    }

    for v in values {
        let _type = type_name(v).capitalize()
        if target == "Any" {
            if !valid_types.contains(_type) {
                return false
            }
        } else if _type != target {
            return false
        }
    }
    return true
}

public sig clamp(value: Any, min: Any, max: Any) {
    if !all_number_type([value, min, max]) {
        throw new TypeException("Value, min, and max must all be numeric types")
    }
    if min > max {
        throw new TypeException("Min cannot be greater than max")
    }
    if value < min { return min }
    if value > max { return max }
    return value
}

public sig reassign(value: Any&, to: Any, type_change = false, strict = false) {
    let expected_type = type_name(value).capitalize()
    var next_val = to

    if type_change {
        next_val = try_cast(next_val, expected_type) ?? next_val
    }

    let actual_type = type_name(next_val).capitalize()
    if strict && !is_instance(next_val, expected_type) {
        throw new TypeException("Expected a ${expected_type} but got ${actual_type}")
    }

    return value = next_val
}
