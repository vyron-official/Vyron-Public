# png

PNG read/write and basic image operations via libpng.

```
import png
```

png - read and write PNG images through libpng's simplified API.

  import png
  var img = png.read("photo.png")            # always decoded to 8-bit RGBA
  println(img.width, img.height)
  println(img.pixel(0, 0))                   # [r, g, b, a]
  img.put(1, 1, [255, 0, 0, 255])
  var small = img.resize(32, 32)             # nearest neighbour
  small.grayscale().save("small_gray.png")
  var blank = png.create(64, 64, [0, 0, 0, 255])
  println(png.info("photo.png"))             # {width: .., height: ..}

Pixels live in `img.data`, a flat Int[] (R,G,B,A per pixel, row-major).
Use `var` (not `let`) for images you modify. Errors throw RuntimeException.

## Public API

- `public class Image`
- `public sig create(width: Int, height: Int, rgba: Int[] = [0, 0, 0, 0]) -> Image`
- `public sig info(path: String)`
- `public sig read(path: String) -> Image`
- `public sig write(path: String, width: Int, height: Int, data: Int[]) -> Bool`
