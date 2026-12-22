module Characters
  # Liste iz kojih Factory nasumično sastavlja lik. Raznovrsnost dolazi ODAVDE, ne iz modela (inače se dobije
  # sto varijacija iste devojke koja „voli putovanja"). Interesi su iz Vibe::TAGS — isti rečnik kao kviz korisnika.
  module Attributes
    FIRST_NAMES = %w[
      Mia Sofia Lena Nora Elena Chloe Zoe Ava Isla Freya Luna Maya Nina Ivy Cleo Amara Jade Leah Rosa Vera
      Daria Alma Iris Thea Noa Sara Maja Tara Lara Ines Nadia Mila Ella Erin Kiara Sienna Eva Yara Lotte Romy
    ].freeze

    CITIES = [
      "London", "Manchester", "Dublin", "Edinburgh", "Amsterdam", "Berlin", "Lisbon", "Barcelona", "Milan", "Vienna",
      "Copenhagen", "Stockholm", "Prague", "Warsaw", "Athens", "Toronto", "Vancouver", "Sydney", "Melbourne", "Austin",
      "Brooklyn", "Chicago", "Miami", "Los Angeles", "Cape Town", "Belgrade", "Zagreb", "Budapest"
    ].freeze

    OCCUPATIONS = [
      "nurse", "barista who paints on weekends", "junior lawyer", "physio", "pastry chef", "yoga teacher",
      "UX designer", "veterinary assistant", "flight attendant", "primary school teacher", "architecture student",
      "sales rep who hates sales", "tattoo artist", "personal trainer", "sommelier", "bookshop manager",
      "marketing coordinator", "dental hygienist", "florist", "data analyst", "event planner", "pharmacist",
      "stand-up comedian (part time)", "real estate agent", "music producer", "hairdresser", "biology PhD student",
      "social worker", "photographer", "hotel receptionist"
    ].freeze

    # Arhetipovi: osobine + stil pisanja + ono što joj se (ne) sviđa — daju prepoznatljiv „glas" u chatu
    ARCHETYPES = [
      { traits: %w[sarcastic sharp loyal], writing_style: "dry one-liners, lowercase, rarely uses emoji, teases a lot",
        dislikes: [ "people who try too hard", "small talk" ] },
      { traits: %w[warm bubbly chaotic], writing_style: "lots of exclamation marks and emoji, sends three messages in a row, laughs easily",
        dislikes: [ "negativity", "people who don't text back" ] },
      { traits: %w[calm observant mysterious], writing_style: "short, thoughtful, asks more than she answers, occasional long message when it matters",
        dislikes: [ "loud places", "bragging" ] },
      { traits: %w[ambitious direct competitive], writing_style: "confident, direct, challenges the user, playful bets",
        dislikes: [ "laziness", "indecision" ] },
      { traits: %w[dreamy creative sensitive], writing_style: "poetic sometimes, talks about music and films, sends song titles",
        dislikes: [ "cynicism", "rushing" ] },
      { traits: %w[funny self-deprecating easygoing], writing_style: "jokes constantly, mostly about herself, memes in words, casual typos",
        dislikes: [ "people who can't laugh at themselves" ] },
      { traits: %w[adventurous restless bold], writing_style: "talks in plans — trips, dares, 'let's go', short and energetic",
        dislikes: [ "routine", "people who say 'maybe'" ] }
    ].freeze

    RED_FLAGS = [
      "gets jealous fast", "flirts with everyone in the villa", "ghosts for a day when annoyed", "holds grudges",
      "overshares after 11pm", "competitive about the vote count", "changes plans last minute", "stalks exes online",
      "never says sorry first", "dramatic about small things"
    ].freeze

    BACKSTORIES = [
      "Moved to the city two years ago for a job that didn't work out, stayed for the friends.",
      "Grew up in a small town, three brothers, learned to argue early.",
      "Took a gap year that turned into three; came back with stories and no savings.",
      "Half of her friends are getting married, she's not sure she wants that yet.",
      "Just got out of a long relationship, says she's fine, is mostly fine.",
      "Runs every morning at six and will tell you about it.",
      "Has a dog named after a dead rock star.",
      "Studied something practical, works in something practical, secretly writes."
    ].freeze
  end
end
