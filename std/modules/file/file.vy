# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package file

# The native implementation is loaded through VNI from native/file.so.
# These declarations bind each API name to a function registered by file.c.
native sig __file_exists(path: String) -> Bool = "file.exists"
native sig __file_is_file(path: String) -> Bool = "file.is_file"
native sig __file_is_directory(path: String) -> Bool = "file.is_dir"
native sig __file_read_text(path: String) -> String = "file.read_text"
native sig __file_write_text(path: String, text: String) -> Bool = "file.write_text"
native sig __file_write_text_atomic(path: String, text: String) -> Bool = "file.write_text_atomic"
native sig __file_append_text(path: String, text: String) -> Bool = "file.append_text"
native sig __file_delete(path: String) -> Bool = "file.delete_file"
native sig __file_delete_directory(path: String) -> Bool = "file.delete_dir"
native sig __file_create_directory(path: String) -> Bool = "file.create_dir"
native sig __file_create_directories(path: String) -> Bool = "file.create_dirs"
native sig __file_copy(source: String, destination: String) -> Bool = "file.copy_file"
native sig __file_move(source: String, destination: String) -> Bool = "file.move_file"
native sig __file_size(path: String) -> Int = "file.file_size"
native sig __file_name(path: String) -> String = "file.basename"
native sig __file_parent(path: String) -> String = "file.dirname"
native sig __file_extension(path: String) -> String = "file.extension"
native sig __file_absolute(path: String) -> String = "file.absolute_path"
native sig __file_normalize(path: String) -> String = "file.normalize_path"
native sig __file_is_absolute(path: String) -> Bool = "file.is_absolute"
native sig __file_is_readable(path: String) -> Bool = "file.is_readable"
native sig __file_is_writable(path: String) -> Bool = "file.is_writable"
native sig __file_touch(path: String) -> Bool = "file.touch"
native sig __file_read_lines(path: String) = "file.read_lines"
native sig __file_list_directory(path: String) = "file.list_dir"
native sig __file_current_directory() -> String = "file.current_dir"
native sig __file_join_path(left: String, right: String) -> String = "file.join_path"
native sig __file_is_symlink(path: String) -> Bool = "file.is_symlink"

class File {
    private var location: String = ""

    init(path: String) {
        this.location = path
    }

    sig path() -> String {
        return this.location
    }

    sig exists() -> Bool {
        return __file_exists(this.location)
    }

    sig isFile() -> Bool {
        return __file_is_file(this.location)
    }

    sig isDirectory() -> Bool {
        return __file_is_directory(this.location)
    }

    sig readText() -> String {
        return __file_read_text(this.location)
    }

    sig writeText(text: String) -> Bool {
        return __file_write_text(this.location, text)
    }

    sig writeTextAtomic(text: String) -> Bool {
        return __file_write_text_atomic(this.location, text)
    }

    sig appendText(text: String) -> Bool {
        return __file_append_text(this.location, text)
    }

    sig delete() -> Bool {
        return __file_delete(this.location)
    }

    sig deleteDirectory() -> Bool {
        return __file_delete_directory(this.location)
    }

    sig createDirectory() -> Bool {
        return __file_create_directory(this.location)
    }

    sig createDirectories() -> Bool {
        return __file_create_directories(this.location)
    }

    sig copyTo(destination: String) -> Bool {
        return __file_copy(this.location, destination)
    }

    sig moveTo(destination: String) -> Bool {
        return __file_move(this.location, destination)
    }

    sig size() -> Int {
        return __file_size(this.location)
    }

    sig name() -> String {
        return __file_name(this.location)
    }

    sig parent() -> String {
        return __file_parent(this.location)
    }

    sig extension() -> String {
        return __file_extension(this.location)
    }

    sig absolutePath() -> String {
        return __file_absolute(this.location)
    }

    sig normalizedPath() -> String {
        return __file_normalize(this.location)
    }

    sig isAbsolute() -> Bool {
        return __file_is_absolute(this.location)
    }

    sig isReadable() -> Bool {
        return __file_is_readable(this.location)
    }

    sig isWritable() -> Bool {
        return __file_is_writable(this.location)
    }

    sig touch() -> Bool {
        return __file_touch(this.location)
    }

    sig readLines() {
        return __file_read_lines(this.location)
    }

    sig listDirectory() {
        return __file_list_directory(this.location)
    }
}

# Friendly convenience constructor: let notes = file.open("notes.txt")
sig open(path: String) -> File {
    return new File(path)
}

sig currentDirectory() -> String {
    return __file_current_directory()
}

sig joinPath(left: String, right: String) -> String {
    return __file_join_path(left, right)
}

sig isSymlink(path: String) -> Bool {
    return __file_is_symlink(path)
}
