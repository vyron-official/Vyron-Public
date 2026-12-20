# Copyright (c) 2026 Samuel Orji. All rights reserved.
# Proprietary software: Vyron Commercial License 1.0 (see LICENSE).
# Copying, forking, modifying, redistributing or rebranding is prohibited.

import base64
import crypto
import jpeg
import png
import sqlite
import testing
import xml2
import zlib

let suite = new testing.TestSuite("Vyron native AArch64 standard library")
suite.equal(crypto.sha256("abc"), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "OpenSSL SHA-256 known vector")
suite.equal(base64.decode_text(base64.encode_text("Vyron ✓")), "Vyron ✓", "Base64 UTF-8 round trip")
let binary = [0, 1, 2, 3, 127, 128, 254, 255]
let packed = zlib.compress("Vyron native smoke")
suite.equal(zlib.decompress(packed), "Vyron native smoke", "zlib compress/decompress")
suite.is_true(zlib.crc32("123456789") == 3421780262, "zlib CRC-32 known vector")

let db = sqlite.open(":memory:")
db.execute("CREATE TABLE item(id INTEGER PRIMARY KEY, value TEXT)")
db.execute_values("INSERT INTO item(value) VALUES (?)", ["CFFI / SQLite"])
let row = db.query_one("SELECT value FROM item WHERE id = 1")
suite.equal(row["value"], "CFFI / SQLite", "SQLite prepared parameter and text column")
let repeated = db.prepare("SELECT ?")
repeated.bind_text(1, "retained binding")
suite.equal(repeated.step(), sqlite.ROW, "SQLite prepared statement first execution")
suite.equal(repeated.column(0), "retained binding", "SQLite prepared statement bound text")
suite.is_true(repeated.reset(), "SQLite statement reset")
suite.equal(repeated.step(), sqlite.ROW, "SQLite prepared statement re-execution")
suite.equal(repeated.column(0), "retained binding", "SQLite reset preserves bindings")
suite.is_true(repeated.reset(), "SQLite statement reset before clear")
repeated.clear_bindings()
suite.equal(repeated.step(), sqlite.ROW, "SQLite statement after clear bindings")
suite.is_null(repeated.column(0), "SQLite clear bindings sets parameters to NULL")
repeated.finalize()
db.close()

let decoded = png.create(1, 1, [255, 0, 0, 255])
suite.equal(decoded.width, 1, "PNG image width")
suite.equal(decoded.height, 1, "PNG image height")
suite.equal(decoded.pixel(0, 0), [255, 0, 0, 255], "PNG RGBA pixel access")

let xml = xml2.parse("<root id=\"7\"><name>Vyron</name></root>")
suite.equal(xml.name, "root", "XML root element")
suite.equal(xml.attr("id"), "7", "XML root attribute")
suite.equal(xml.find("name").text, "Vyron", "XML child text")

let jpeg_header = [255, 216, 255, 192, 0, 11, 8, 0, 1, 0, 1, 1, 1, 17, 0,
                   255, 218, 0, 8, 1, 1, 0, 0, 63, 0]
let jpeg_info = jpeg.info_bytes(jpeg_header)
suite.equal(jpeg_info["width"], 1, "JPEG frame width parse")
suite.equal(jpeg_info["height"], 1, "JPEG frame height parse")

suite.report()
suite.assert_all()
