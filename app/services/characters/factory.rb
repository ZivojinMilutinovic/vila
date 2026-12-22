module Characters
  # Fabrika likova: nasumično uzorkuje atribute (Attributes), sastavlja kartu lika (persona) i generiše slike
  # (Images::Generator). Lik nastaje kao DRAFT — čovek odobrava profil i svaku sliku u admin delu pre objave.
  # Bez LLM-a u ovom koraku: tagline i bio se slažu iz šablona (jeftino, deterministično); kasnije ih model može
  # doterati kao poseban korak.
  class Factory
    PHOTOS_PER_CHARACTER = 4

    def initialize(rng: Random, image_generator: Images::Generator.current)
      @rng = rng
      @images = image_generator
    end

    def self.generate!(count, rng: Random, season: nil)
      factory = new(rng: rng)
      Array.new(count) { factory.build!(season: season) }
    end

    def build!(season: nil)
      archetype = Attributes::ARCHETYPES.sample(random: @rng)
      interests = Vibe::TAGS.sample(3 + @rng.rand(3), random: @rng)
      name = unique_name
      age = Character::AGE_MIN + @rng.rand(13)   # 21–33: ciljna grupa, nedvosmisleno punoletna
      occupation = Attributes::OCCUPATIONS.sample(random: @rng)
      city = Attributes::CITIES.sample(random: @rng)

      character = Character.create!(
        name: name, age: age, city: city, occupation: occupation, season: season,
        selectivity: 1 + @rng.rand(5), tier: (@rng.rand(5).zero? ? :top : :standard), status: :draft,
        tagline: tagline(archetype, interests),
        bio: bio(name, age, occupation, city, archetype, interests),
        persona: {
          "traits" => archetype[:traits],
          "writing_style" => archetype[:writing_style],
          "dislikes" => archetype[:dislikes],
          "interests" => interests,
          "red_flags" => Attributes::RED_FLAGS.sample(2, random: @rng),
          "backstory" => Attributes::BACKSTORIES.sample(random: @rng)
        }
      )
      attach_photos(character)
      character
    end

    private

    def unique_name
      pool = Attributes::FIRST_NAMES - Character.pluck(:name)
      pool = Attributes::FIRST_NAMES if pool.empty?
      pool.sample(random: @rng)
    end

    def tagline(archetype, interests)
      "#{archetype[:traits].first.capitalize}, #{archetype[:traits].second}, into #{interests.first(2).join(' and ')}."
    end

    def bio(name, age, occupation, city, archetype, interests)
      "#{name}, #{age}, #{occupation} in #{city}. #{archetype[:traits].map(&:capitalize).join(', ')}. " \
        "Weekends are for #{interests.first(3).join(', ')}. Will judge your playlist."
    end

    # Prva slika je „glavno lice", ostale scene iz istog lica (Images::Generator drži identitet)
    def attach_photos(character)
      PHOTOS_PER_CHARACTER.times do |i|
        scene = i.zero? ? :portrait : Images::Generator::SCENES.sample(random: @rng)
        blob = @images.generate(character, scene: scene, seed: character.id * 100 + i)
        photo = character.photos.create!(kind: :profile, position: i, caption: scene.to_s.humanize)
        photo.image.attach(io: StringIO.new(blob.data), filename: blob.filename, content_type: blob.content_type)
      end
    end
  end
end
