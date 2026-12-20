# jpeg

JPEG header, size and EXIF orientation inspection (pure Vyron).

```
import jpeg
```

jpeg - JPEG inspection: size, components, progressive flag, JFIF density and
EXIF orientation, parsed in pure Vyron (no decoder required).

  import jpeg
  let i = jpeg.info("photo.jpg")
  println(i["width"], i["height"], i["components"], i["progressive"])
  println(i["orientation"])          # EXIF 1..8 (1 = upright), 0 if absent
  println(jpeg.is_jpeg("photo.jpg"))

Pixel decoding is intentionally not offered: libjpeg's decoder needs
version-specific C structs and aborts the process on bad input. Convert with
an external tool to PNG and use the `png` module for pixel access.

## Public API

- `public sig is_jpeg_bytes(data: Int[]) -> Bool`
- `public sig is_jpeg(path: String) -> Bool`
- `public sig info_bytes(data: Int[])`
- `public sig info(path: String)`
- `public sig needs_rotation(path: String) -> Bool`
