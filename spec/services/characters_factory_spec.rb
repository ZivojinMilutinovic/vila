require "rails_helper"

RSpec.describe Characters::Factory do
  # A28 — fabrika: N nacrta, 4 slike svaki, jedinstvena imena, punoletne, interesi iz rečnika
  it "generiše nacrte sa slikama i kartom lika" do
    characters = described_class.generate!(3, rng: Random.new(7))
    expect(characters.size).to eq 3
    expect(characters.map(&:name).uniq.size).to eq 3
    characters.each do |c|
      expect(c).to be_draft
      expect(c.approved?).to be false
      expect(c.age).to be_between(Character::AGE_MIN, 33)
      expect(c.photos.size).to eq Characters::Factory::PHOTOS_PER_CHARACTER
      expect(c.photos.all? { |p| p.image.attached? }).to be true
      expect(c.photos.map { |p| p.image.content_type }).to all(eq "image/png")   # SVG se ne prikazuje kroz ActiveStorage
      expect(c.photos.first.image.download[0, 8]).to eq Images::Png::SIGNATURE
      expect(c.photos.map(&:approved?)).to all(be false)
      expect(c.interests - Vibe::TAGS).to be_empty
      expect(c.persona["writing_style"]).to be_present
      expect(c.red_flags.size).to eq 2
      expect(c.tagline.length).to be <= 120
    end
    # isti seed = isti likovi (reproduktivnost)
    again = described_class.generate!(1, rng: Random.new(7)).first
    expect(again.persona["traits"]).to eq characters.first.persona["traits"]
  end

  it "job ograničava količinu po pozivu" do
    expect { CharacterFactoryJob.new.perform(2) }.to change(Character, :count).by(2)
    expect(CharacterFactoryJob::MAX_PER_RUN).to eq 20
  end

  it "lik mlađi od #{Character::AGE_MIN} ne može da postoji" do
    expect(build(:character, age: 20)).not_to be_valid
    expect(build(:character, age: Character::AGE_MIN)).to be_valid
  end
end
