# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

package native_lib
import exception

# Shared-library path resolver for the bundled standard-library dependencies.
# The staged native directory is Android/Termux AArch64; other targets must
# supply VYRON_NATIVE_DIR or provide their own compatible libraries.

import cffi
import fs
import os
import path
import process

private sig __has_native_dir(root: String) -> Bool {
  if root == "" { return false }
  return fs.is_directory(root + "/native/aarch64")
}

# When `vyron` is invoked through the convenience symlink in $PREFIX/bin,
# process.executable() may report that symlink path rather than the resolved
# /opt/vyron/VERSION/bin/vyron path. Search the sibling versioned install tree.
private sig __find_packaged_root(prefix: String) -> String {
  if prefix == "" { return "" }
  let install_root = prefix + "/opt/vyron"
  if fs.is_directory(install_root) == false { return "" }
  for version in fs.list(install_root) {
    let root = install_root + "/" + version + "/share/vyron/" + version + "/std"
    if __has_native_dir(root) { return root }
  }
  return ""
}

public sig stdlib_root() -> String {
  let explicit_root = os.env("VYRON_STDLIB_ROOT")
  if explicit_root != null && __has_native_dir(str(explicit_root)) {
    return str(explicit_root)
  }

  let explicit_std = os.env("VYRON_STDLIB")
  if explicit_std != null && __has_native_dir(str(explicit_std)) {
    return str(explicit_std)
  }

  # Packaged Termux layout:
  # PREFIX/opt/vyron/VERSION/bin/vyron
  # PREFIX/opt/vyron/VERSION/share/vyron/VERSION/std
  let executable = process.executable()
  if executable != null {
    let bin_dir = path.dirname(str(executable))
    let version_root = path.dirname(bin_dir)
    let version = path.basename(version_root)
    let packaged_root = version_root + "/share/vyron/" + version + "/std"
    if __has_native_dir(packaged_root) { return packaged_root }

    let prefix_root = __find_packaged_root(path.dirname(bin_dir))
    if prefix_root != "" { return prefix_root }
  }

  # Source checkout and development build layouts.
  let current = os.cwd()
  if __has_native_dir(current + "/std") { return current + "/std" }
  if __has_native_dir(current) { return current }

  throw new exception.RuntimeException("Cannot locate Vyron std/native/aarch64. Set VYRON_STDLIB_ROOT or VYRON_NATIVE_DIR.")}

public sig native_directory() -> String {
  let explicit = os.env("VYRON_NATIVE_DIR")
  if explicit != null && fs.is_directory(str(explicit)) {
    return str(explicit)
  }
  if os.platform() != "android" {
    throw new exception.RuntimeException("Bundled native libraries target Android/Termux AArch64 only; set VYRON_NATIVE_DIR to compatible host libraries.")  }
  return stdlib_root() + "/native/aarch64"
}

public sig library_path(filename: String) -> String {
  if filename == "" || filename.contains("/") || filename.contains("\\") || filename.contains("..") {
    throw new exception.RuntimeException("library_path expects a plain shared-library filename")  }
  let result = native_directory() + "/" + filename
  if fs.is_file(result) == false {
    throw new exception.RuntimeException("Native dependency is missing: " + result)  }
  return result
}

public sig open_library(filename: String) -> Int {
  return cffi.open(library_path(filename))
}

public class SharedLibrary {
  private var handle: Int = 0
  private var filename: String = ""

  init(filename: String) {
    this.filename = filename
    this.handle = open_library(filename)
  }

  public sig id() -> Int { return this.handle }
  public sig name() -> String { return this.filename }
  public sig has(symbol: String) -> Bool {
    if this.handle == 0 { throw new exception.RuntimeException("shared library is closed")}
    return cffi.has_symbol(this.handle, symbol)
  }
  public sig symbols() -> String[] {
    if this.handle == 0 { throw new exception.RuntimeException("shared library is closed")}
    return cffi.symbols(this.handle)
  }
  public sig close() -> Bool {
    if this.handle == 0 { return false }
    let closed = cffi.close(this.handle)
    if closed { this.handle = 0 }
    return closed
  }
}
