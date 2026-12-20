# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package fs

# Predicates return false on missing paths or query errors.
public native sig exists(path: String) -> Bool = "__vyron_builtin_fs_exists"
public native sig is_file(path: String) -> Bool = "__vyron_builtin_fs_is_file"
public native sig is_directory(path: String) -> Bool = "__vyron_builtin_fs_is_directory"

# Mutations return success. remove_all returns the number of entries removed.
public native sig create_directory(path: String) -> Bool = "__vyron_builtin_fs_create_directory"
public native sig create_directories(path: String) -> Bool = "__vyron_builtin_fs_create_directories"
public native sig remove(path: String) -> Bool = "__vyron_builtin_fs_remove"
public native sig remove_all(path: String) -> Int = "__vyron_builtin_fs_remove_all"
public native sig rename(source: String, destination: String) -> Bool = "__vyron_builtin_fs_rename"
public native sig copy_file(source: String, destination: String) -> Bool = "__vyron_builtin_fs_copy_file"

public native sig size(path: String) -> Int = "__vyron_builtin_fs_size"
public native sig absolute(path: String) -> String = "__vyron_builtin_fs_absolute"
public native sig list(path: String) -> String[] = "__vyron_builtin_fs_list"
public native sig read_text(path: String) -> String = "__vyron_builtin_fs_read_text"
public native sig write_text(path: String, content: String) -> Bool = "__vyron_builtin_fs_write_text"
public native sig append_text(path: String, content: String) -> Bool = "__vyron_builtin_fs_append_text"
