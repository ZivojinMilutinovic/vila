module Usage
  # Dnevni limit poruka po planu (poruke koje je korisnik POSLAO). Dan je u config.time_zone.
  module Meter
    def self.sent_today(user)
      UsageDay.for(user)&.messages_count.to_i
    end

    def self.limit(user)
      user.plan.daily_message_limit
    end

    def self.remaining(user)
      [ limit(user) - sent_today(user), 0 ].max
    end

    def self.allow?(user)
      remaining(user).positive?
    end

    # Koliko aktivnih chatova sme (plan.max_active_chats); novi match preko toga čeka (Match#waiting)
    def self.chat_slot_available?(user)
      user.matches.active.count < user.plan.max_active_chats
    end
  end
end
