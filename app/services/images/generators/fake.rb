module Images
  module Generators
    # PNG placeholder 600×800: vertikalni gradijent iz seed-a + svetliji krug („lice"). Dovoljno za dev, QA i specove,
    # a prolazi kroz ActiveStorage varijante kao prava fotografija. Ime i scena idu u naziv fajla, ne u sliku.
    class Fake
      WIDTH = 600
      HEIGHT = 800
      PALETTES = [
        [ [ 255, 79, 139 ], [ 122, 31, 162 ] ], [ [ 255, 159, 67 ], [ 238, 82, 83 ] ], [ [ 72, 219, 251 ], [ 10, 189, 227 ] ],
        [ [ 29, 209, 161 ], [ 16, 172, 132 ] ], [ [ 254, 202, 87 ], [ 255, 159, 67 ] ], [ [ 95, 39, 205 ], [ 52, 31, 151 ] ],
        [ [ 255, 107, 107 ], [ 196, 69, 105 ] ]
      ].freeze
      CIRCLE = { cx: 300, cy: 330, r: 150 }.freeze

      def generate(character, scene:, seed:)
        from, to = PALETTES[seed % PALETTES.length]
        rows = Array.new(HEIGHT) do |y|
          t = y / (HEIGHT - 1).to_f
          color = from.zip(to).map { |a, b| (a + (b - a) * t).round }
          row = color.pack("C*") * WIDTH
          dy = y - CIRCLE[:cy]
          if dy.abs < CIRCLE[:r]
            dx = Math.sqrt(CIRCLE[:r]**2 - dy**2).floor
            x0 = CIRCLE[:cx] - dx
            light = color.map { |c| [ c + 46, 255 ].min }.pack("C*")
            row[x0 * 3, dx * 2 * 3] = light * (dx * 2)
          end
          row
        end
        Images::Generator::Blob.new(data: Images::Png.encode(WIDTH, HEIGHT, rows),
                                    filename: "#{character.name.to_s.parameterize}-#{scene}-#{seed}.png",
                                    content_type: "image/png")
      end
    end
  end
end
