# Third-party notices

This file records third-party native libraries found in the supplied Vyron
0.9.9-beta.2 source archive. It is an identification aid, not a substitute for
the complete license and copyright files shipped by each upstream project.

The staged Android libraries are under `std/native/aarch64/`; the CFFI
runtime's staged libffi binary is under `std/modules/cffi/native/libffi.so`.
The archive's `std/native/README.md` says these files were staged from Termux
packages. The original Termux package manifests and their complete copyright
metadata were not present in the supplied archive. The versions below were
identified from ELF metadata, SONAME filenames, or embedded version strings.
The bundled `libcurl.so` has dynamic dependencies on `libnghttp3.so`,
`libngtcp2_crypto_ossl.so`, `libngtcp2.so`, `libnghttp2.so`, and `libssh2.so`
in addition to the OpenSSL and zlib libraries. Those additional dependencies are
not included in this archive and must be supplied by the Termux environment.

| Bundled library | Detected version / identifier | License family reported by upstream | Upstream license / project |
|---|---|---|---|
| OpenSSL (`libcrypto.so`, `libssl.so`) | 3.6.5 | Apache-2.0 (OpenSSL 3.0 and later) | <https://www.openssl-library.org/source/license/> |
| curl (`libcurl.so`) | 8.22.0 | curl license (MIT/X-inspired; SPDX `curl`) | <https://curl.se/docs/copyright.html> |
| libjpeg-turbo (`libjpeg.so`, versioned copies) | 3.2.0 | IJG license for the libjpeg API; upstream also documents a Modified BSD license for TurboJPEG and associated components | <https://github.com/libjpeg-turbo/libjpeg-turbo/blob/main/LICENSE.md> |
| libpng (`libpng.so`, `libpng16.so`) | 1.6.59 | PNG Reference Library License v2 | <https://sourceforge.net/projects/libpng/files/libpng16/1.6.59/LICENSE.md/download> |
| SQLite (`libsqlite3.so`, versioned copies) | 3.53.4 | Public domain | <https://sqlite.org/copyright.html> |
| libxml2 (`libxml2.so`, versioned copies) | SONAME `libxml2.so.16`; exact upstream version not identified from embedded strings | MIT | <https://github.com/GNOME/libxml2/blob/master/Copyright> |
| zlib (`libz.so`, versioned copies) | 1.3.2 | zlib License | <https://www.zlib.net/zlib_license.html> |
| libffi (`std/modules/cffi/native/libffi.so`) | 3.8.0 | MIT-style libffi license | <https://github.com/libffi/libffi/blob/master/LICENSE> |

## Distribution obligations and unresolved provenance

- Keep the upstream copyright, license, and attribution notices with any
  redistribution of these binaries. Consult each upstream license before
  changing, packaging, or advertising a distribution.
- The libjpeg-turbo upstream license explains that the IJG `README.ijg` must be
  included for libjpeg API binary distributions. That file was not present in
  the supplied Vyron archive. Retrieve and include the exact upstream notice
  before redistributing the staged libjpeg binary.
- The exact Termux package names, package revisions, source package URLs,
  build recipes, and complete license payloads for these staged binaries were
  not supplied. This archive inspection cannot prove that the staged files are
  byte-for-byte the official Termux package builds or that every required
  notice is included.
- The `libpng.so` and `libpng16.so` files have identical SHA-256 hashes; the
  same is true for the versioned aliases of several other libraries. They are
  repeated copies in the archive, not separate upstream projects.
- Before publishing a binary bundle containing `std/native/aarch64/`, obtain
  the original Termux package metadata and license files, verify each binary's
  provenance, and ensure all required notices are shipped. Until then, treat
  this as a preliminary inventory and do not describe the binary bundle as
  having completed a legal compliance audit.

The Vyron and KyronJIT source license is described in `LICENSE` and `NOTICE`.
That license does not replace the separate terms of the third-party libraries
listed above.
