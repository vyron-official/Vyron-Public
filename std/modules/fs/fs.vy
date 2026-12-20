# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

native sig exists(path) = "fs.exists"
native sig read_text(path) = "fs.read_text"
native sig write_text(path, text) = "fs.write_text"
native sig read_lines(path) = "fs.read_lines"
native sig write_lines(path, lines) = "fs.write_lines"
native sig mkdir(path) = "fs.mkdir"
native sig remove(path) = "fs.remove"
native sig list_dir(path) = "fs.list_dir"

native sig is_file(path) = "fs.is_file"
native sig is_dir(path) = "fs.is_dir"
native sig append_text(path, text) = "fs.append_text"
native sig copy(source, destination) = "fs.copy"
native sig rename(source, destination) = "fs.rename"
