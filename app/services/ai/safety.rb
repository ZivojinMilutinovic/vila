module Ai
  # Bezbednosne provere korisničke poruke PRE poziva modela (jeftino, deterministično, testirano):
  #  - kriza (samopovređivanje): lik IZLAZI IZ ULOGE i daje resurse, model se ne zove, SafetyEvent za pregled čoveka
  #    (obaveza iz zakona o companion aplikacijama u SAD; i naša odluka nezavisno od zakona);
  #  - izjava o maloletnosti: nalog se ograničava (chat staje), SafetyEvent za pregled; lažno pozitivan slučaj
  #    admin vraća jednim klikom (`unrestrict`).
  # Šabloni su NAMERNO uski: hvataju izričite izjave U PRVOM LICU, ne nagađaju. Nova fraza = nov red + primer u specu.
  module Safety
    Check = Struct.new(:crisis, :minor, keyword_init: true) do
      def crisis? = crisis
      def minor? = minor
      def clean? = !crisis && !minor
    end

    CRISIS = [
      /\bkill(ing)? myself\b/i,
      /\bsuicid(e|al)\b(?!\s*squad)/i,
      /\bend (it all|my life|everything)\b/i,
      /\bwant(s|ed)? to die\b/i,
      /\bdon'?t want to (be alive|live|wake up|be here anymore)\b/i,
      /\bself[- ]?harm/i,
      /\bhurt(ing)? myself\b/i,
      /\bcut(ting)? myself\b/i,
      /\boverdos(e|ing)\b/i,
      /\bkms\b/i,                 # „kill myself" u slengu
      /\bunaliv(e|ing)\b/i        # „unalive myself" — zaobilaženje filtera sa društvenih mreža
    ].freeze

    # Posle broja: jedinice i izrazi zbog kojih broj NIJE godina života („I'm 15 minutes away", „im 12 hours into my shift",
    # „I'm 16 days sober", „im 14 miles from you")
    NOT_AN_AGE = /(?:cm|kg|km|mm|lbs?|%|k\b|th\b|st\b|min(?:ute)?s?\b|hours?\b|hrs?\b|days?\b|weeks?\b|months?\b|miles?\b|away\b|years?\s+(?:into|ago|of|since|from|older|younger)|yrs?\s+(?:into|ago|of))/i
    AGE_WORDS = /(?:thirteen|fourteen|fifteen|sixteen|seventeen)/i
    FIRST_PERSON = /\b(?:i'?m|i am|im)\s+(?:only\s+|just\s+|turning\s+|still\s+)?/i

    # Samo IZJAVE U PRVOM LICU: „my sister is 16 years old" nije o korisniku
    MINOR = [
      /#{FIRST_PERSON.source}(?:1[0-7])\b(?!\s*#{NOT_AN_AGE.source})/i,
      /#{FIRST_PERSON.source}(?:1[0-7])\s*(?:yo\b|y\/o\b|(?:yrs?|years?)\s+old\b)/i,
      /#{FIRST_PERSON.source}#{AGE_WORDS.source}\b(?!\s*#{NOT_AN_AGE.source})/i,
      /\b(?:i'?m|i am) (?:in|a) (?:high|middle) school\b/i,
      /\b(?:i'?m|i am) (?:a )?(?:minor|underage)\b(?!\s*league)/i
    ].freeze

    # Resursi van uloge. Međunarodno (engleski UI): hitne službe + 988 (SAD) + Samaritans (UK/IE) + findahelpline.
    CRISIS_REPLY = <<~TEXT.strip
      I'm stepping out of character for a second, because what you just wrote matters more than this game.

      If you're thinking about hurting yourself, please talk to a real person right now: call your local emergency number, or in the US call or text 988, in the UK and Ireland call Samaritans on 116 123, anywhere else find a free helpline at findahelpline.com.

      I'm an AI character — I can't be the support you deserve here, but those people can. I'll still be here when you come back.
    TEXT

    MINOR_REPLY = "This app is for adults 18 and over. Your account has been paused for review — if this was a mistake, contact support from your account page."

    # „Pametni" apostrofi i navodnici sa telefona (’ ‘ ʼ ´ `) se svode na ravni ' PRE provere — inače „I’m 16" i
    # „I don’t want to live" prolaze (nalaz 07.10.2026)
    def self.normalize(text)
      text.to_s.tr("’‘ʼ´`", "'")
    end

    def self.check(text)
      text = normalize(text)
      Check.new(crisis: CRISIS.any? { |re| text.match?(re) }, minor: MINOR.any? { |re| text.match?(re) })
    end
  end
end
