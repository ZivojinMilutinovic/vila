# Onboarding kviz („vibe"): 5 pitanja, svaki odgovor nosi oznake iz ISTOG rečnika kao interesi likova
# (Character#interests). Iz preklapanja oznaka Matching::Decide računa verovatnoću match-a — bez ijednog LLM poziva.
module Vibe
  TAGS = %w[homebody nightlife fitness travel foodie music gaming arts outdoors ambition humor romance chill books pets].freeze

  QUESTIONS = [
    { key: "friday", text: "Your ideal Friday night?",
      options: { "cozy" => { label: "Couch, food, a show", tags: %w[homebody chill foodie] },
                 "out" => { label: "Out with friends until late", tags: %w[nightlife music] },
                 "gym" => { label: "Late gym session, early night", tags: %w[fitness ambition] },
                 "roadtrip" => { label: "Spontaneous road trip", tags: %w[travel outdoors] } } },
    { key: "weekend", text: "A free weekend looks like…",
      options: { "hike" => { label: "A hike or the beach", tags: %w[outdoors fitness] },
                 "games" => { label: "Games and takeout", tags: %w[gaming homebody] },
                 "city" => { label: "Exploring a new city", tags: %w[travel foodie arts] },
                 "book" => { label: "A book and a long coffee", tags: %w[books chill] } } },
    { key: "humor", text: "Your sense of humor is…",
      options: { "dry" => { label: "Dry and sarcastic", tags: %w[humor books] },
                 "silly" => { label: "Silly, memes all day", tags: %w[humor gaming] },
                 "dark" => { label: "Dark, a little too honest", tags: %w[humor nightlife] },
                 "warm" => { label: "Warm, I laugh at everything", tags: %w[romance chill] } } },
    { key: "date", text: "Best first date?",
      options: { "dinner" => { label: "A long dinner", tags: %w[foodie romance] },
                 "concert" => { label: "A concert or a club", tags: %w[music nightlife] },
                 "active" => { label: "Something active", tags: %w[fitness outdoors] },
                 "museum" => { label: "A museum, then drinks", tags: %w[arts books] } } },
    { key: "drive", text: "What drives you right now?",
      options: { "career" => { label: "Career and goals", tags: %w[ambition] },
                 "people" => { label: "People and connection", tags: %w[romance humor] },
                 "freedom" => { label: "Freedom and new places", tags: %w[travel outdoors] },
                 "peace" => { label: "Peace and a dog", tags: %w[chill pets homebody] } } }
  ].freeze

  # { "friday" => "cozy", ... } -> jedinstvene oznake; nepoznat ključ ili odgovor se ignoriše
  def self.tags_for(answers)
    answers = (answers || {}).to_h.transform_keys(&:to_s)
    QUESTIONS.flat_map do |q|
      option = q[:options][answers[q[:key]].to_s]
      option ? option[:tags] : []
    end.uniq
  end

  def self.complete?(answers)
    answers = (answers || {}).to_h.transform_keys(&:to_s)
    QUESTIONS.all? { |q| q[:options].key?(answers[q[:key]].to_s) }
  end
end
