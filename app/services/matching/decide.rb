module Matching
  # Da li lik „uzvraća" like. Verovatnoća = osnova + poklapanje interesa (vibe kviz × interesi lika) − izbirljivost
  # + reputacija korisnika, uz malo šuma. Top-rangirane su izbirljivije, pa match ima vrednost. Novom korisniku
  # se garantuje match posle GUARANTEE_AFTER like-ova bez ijednog — inače ode. `rng` je ubrizgan (specovi).
  class Decide
    BASE = 0.35
    OVERLAP_WEIGHT = 0.45
    SELECTIVITY_WEIGHT = 0.08
    REPUTATION_WEIGHT = 0.05
    MIN = 0.05
    MAX = 0.95
    GUARANTEE_AFTER = 3

    def initialize(user, character, rng: Random)
      @user = user
      @character = character
      @rng = rng
    end

    # Jaccard poklapanje oznaka 0.0–1.0
    def overlap
      mine = @user.vibe_tags
      theirs = @character.interests
      return 0.0 if mine.empty? || theirs.empty?

      (mine & theirs).size.to_f / (mine | theirs).size
    end

    def probability
      p = BASE + OVERLAP_WEIGHT * overlap - SELECTIVITY_WEIGHT * (@character.selectivity - 3) +
          REPUTATION_WEIGHT * @user.reputation.clamp(-3, 3)
      p.clamp(MIN, MAX)
    end

    def guaranteed?
      @user.matches.none? && @user.swipes.like.count >= GUARANTEE_AFTER
    end

    def match?
      guaranteed? || @rng.rand < probability
    end

    # Početni afinitet: 10 + do 40 od poklapanja
    def initial_affinity
      10 + (overlap * 40).round
    end
  end
end
