module Images
  # Adapter za generisanje slika likova. Bez IMAGE_API_KEY (i uvek u testu): Fake — SVG placeholder sa inicijalima
  # i bojom iz seed-a, pa dev baza ima „slike" bez ijednog poziva. Pravi provajder (fal.ai / Replicate: referentni
  # model koji drži isto lice) se dodaje kao Generators::<Ime> sa istim ugovorom.
  module Generator
    SCENES = %i[cafe gym beach city evening].freeze

    Blob = Struct.new(:data, :filename, :content_type, keyword_init: true)

    def self.current
      Thread.current[:image_generator_override] || default
    end

    def self.with(generator)
      previous = Thread.current[:image_generator_override]
      Thread.current[:image_generator_override] = generator
      yield
    ensure
      Thread.current[:image_generator_override] = previous
    end

    def self.default
      Generators::Fake.new
    end
  end
end
