require "zlib"

module Images
  # Minimalni PNG enkoder (RGB 8-bit, bez filtera) — da Fake generator pravi PNG bez libvips-a i bez spoljnih gemova.
  # ActiveStorage SVG servira kao `application/octet-stream` + attachment (XSS zaštita), pa <img> SVG placeholder
  # ne prikazuje (nalaz 07.10.2026); PNG prolazi i kroz varijante kao prave fotografije.
  module Png
    SIGNATURE = "\x89PNG\r\n\x1A\n".b

    # rows: niz binarnih stringova, svaki dužine width * 3 (RGB bajtovi)
    def self.encode(width, height, rows)
      raise ArgumentError, "rows" unless rows.size == height && rows.all? { |r| r.bytesize == width * 3 }

      raw = rows.map { |r| "\x00".b + r }.join
      ihdr = [ width, height, 8, 2, 0, 0, 0 ].pack("NNCCCCC")
      SIGNATURE + chunk("IHDR", ihdr) + chunk("IDAT", Zlib::Deflate.deflate(raw, Zlib::BEST_SPEED)) + chunk("IEND", "".b)
    end

    def self.chunk(type, data)
      [ data.bytesize ].pack("N") + type.b + data + [ Zlib.crc32(type.b + data) ].pack("N")
    end
  end
end
