# Cela MVP šema u jednoj migraciji (projekat kreće od nule 07.10.2026). Vizuelno: docs/er-dijagram.mermaid.
# Dalje izmene = nove migracije, ova se ne dira.
class CreateVilaSchema < ActiveRecord::Migration[8.1]
  def change
    # --- Nalozi ------------------------------------------------------------------------------------
    create_table :users do |t|
      t.string   :email, null: false
      t.string   :password_digest                 # prazan za nalog koji ulazi samo Google-om
      t.string   :google_uid
      t.string   :nickname                        # ime koje likovi koriste u chatu
      t.integer  :role, null: false, default: 0   # member / admin
      t.integer  :status, null: false, default: 0 # active / restricted (chat ugašen, pregled čoveka) / banned
      t.string   :ban_reason
      t.jsonb    :vibe, null: false, default: {}  # odgovori iz onboarding kviza: { "tags" => [...], "answers" => {...} }
      t.integer  :reputation, null: false, default: 0   # ponašanje u chatu (likovi ga „osećaju" pri match-u)
      t.datetime :age_confirmed_at                # 18+ kapija — bez ovoga nema swipe-a ni chata
      t.datetime :onboarded_at                    # kviz prošao
      t.string   :terms_version                   # Legal::DOCS verzija koja je prihvaćena
      t.datetime :terms_accepted_at
      t.string   :signup_ip                       # signal za admina (N naloga sa iste adrese), nikad automatska blokada
      t.string   :source                          # organic / google / tiktok...
      t.datetime :last_active_at
      t.timestamps
    end
    add_index :users, :email, unique: true
    add_index :users, :google_uid, unique: true, where: "google_uid IS NOT NULL"

    # --- Show: sezone i runde (nedelje) -----------------------------------------------------------
    create_table :seasons do |t|
      t.integer :number, null: false
      t.string  :name, null: false
      t.integer :status, null: false, default: 0   # draft / active / finished
      t.string  :language, null: false, default: "en"
      t.date    :starts_on
      t.date    :ends_on
      t.timestamps
    end
    add_index :seasons, :number, unique: true

    create_table :rounds do |t|
      t.references :season, null: false, foreign_key: true
      t.integer  :number, null: false
      t.datetime :starts_at, null: false          # ponedeljak 00:00
      t.datetime :danger_at, null: false          # četvrtak 12:00 — objava bottom 3
      t.datetime :elimination_at, null: false     # nedelja 20:00
      t.integer  :status, null: false, default: 0 # upcoming / open / danger / closed
      t.integer  :eliminations_count, null: false, default: 2
      t.timestamps
    end
    add_index :rounds, [ :season_id, :number ], unique: true
    add_index :rounds, :status

    # --- Likovi ------------------------------------------------------------------------------------
    create_table :characters do |t|
      t.references :season, foreign_key: true     # nil = u bazenu, još nije ušla u sezonu
      t.string  :name, null: false
      t.integer :age, null: false                 # validacija: najmanje 21 (bezbednosna margina iznad 18)
      t.string  :city
      t.string  :occupation
      t.string  :tagline                          # jedna rečenica na kartici
      t.text    :bio
      t.jsonb   :persona, null: false, default: {}   # karta lika: ličnost, stil pisanja, interesi, granice (Ai::PromptBuilder)
      t.integer :selectivity, null: false, default: 3  # 1 (lako daje match) .. 5 (izbirljiva)
      t.integer :tier, null: false, default: 0    # standard / top (skuplji model, samo pretplatnici)
      t.integer :status, null: false, default: 0  # draft / incoming / active / danger / eliminated / retired
      t.string  :language, null: false, default: "en"
      t.string  :model_override                   # ručno zadat model za ovaj lik (inače po tier-u)
      t.bigint  :immune_round_id                  # imunitet u toj rundi (novajlije prve nedelje; kasnije krediti)
      t.bigint  :entered_round_id
      t.bigint  :eliminated_round_id
      t.datetime :eliminated_at
      t.datetime :approved_at                     # čovek odobrio profil i slike — bez toga lik nije javan
      t.integer :matches_count, null: false, default: 0
      t.timestamps
    end
    add_index :characters, :status
    add_index :characters, [ :season_id, :status ]

    create_table :character_photos do |t|
      t.references :character, null: false, foreign_key: true
      t.integer  :kind, null: false, default: 0   # public / unlockable / story
      t.integer  :position, null: false, default: 0
      t.string   :caption
      t.datetime :approved_at                     # svaka slika prolazi čoveka (punoletan izgled, SFW)
      t.timestamps
    end
    add_index :character_photos, [ :character_id, :kind, :position ]

    # --- Swipe, match, chat -------------------------------------------------------------------------
    create_table :swipes do |t|
      t.references :user, null: false, foreign_key: true
      t.references :character, null: false, foreign_key: true
      t.integer :direction, null: false           # pass / like
      t.boolean :matched, null: false, default: false
      t.timestamps
    end
    add_index :swipes, [ :user_id, :character_id ], unique: true

    create_table :matches do |t|
      t.references :user, null: false, foreign_key: true
      t.references :character, null: false, foreign_key: true
      t.integer  :status, null: false, default: 0  # active / waiting (limit chatova) / ended / read_only / alumni
      t.integer  :affinity, null: false, default: 0
      t.string   :ended_reason
      t.integer  :messages_count, null: false, default: 0
      t.datetime :last_message_at
      t.timestamps
    end
    add_index :matches, [ :user_id, :character_id ], unique: true
    add_index :matches, [ :user_id, :status ]

    create_table :conversations do |t|
      t.references :match, null: false, foreign_key: true, index: { unique: true }
      t.string   :token, null: false               # privatan resurs u URL-u nosi token (pravilo #8 iz odvlasnika)
      t.datetime :safety_flagged_at
      t.timestamps
    end
    add_index :conversations, :token, unique: true

    create_table :messages do |t|
      t.references :conversation, null: false, foreign_key: true
      t.integer :role, null: false                 # user / character / system
      t.integer :kind, null: false, default: 0     # chat / opener / safety / notice
      t.text    :body, null: false
      t.string  :provider                          # fake / openai_compatible
      t.string  :model
      t.integer :prompt_tokens, null: false, default: 0
      t.integer :completion_tokens, null: false, default: 0
      t.decimal :cost_cents, precision: 12, scale: 6, null: false, default: 0
      t.integer :latency_ms
      t.boolean :flagged, null: false, default: false
      t.timestamps
    end
    add_index :messages, [ :conversation_id, :created_at ]

    create_table :memories do |t|
      t.references :conversation, null: false, foreign_key: true, index: { unique: true }
      t.text   :summary, null: false, default: ""
      t.bigint :upto_message_id                    # do koje poruke je sažetak napravljen
      t.timestamps
    end

    # --- Glasanje i rezultati rundi ----------------------------------------------------------------
    create_table :votes do |t|
      t.references :user, null: false, foreign_key: true
      t.references :character, null: false, foreign_key: true
      t.references :round, null: false, foreign_key: true
      t.date :voted_on, null: false                # jedan besplatan glas dnevno po korisniku
      t.datetime :created_at, null: false
    end
    add_index :votes, [ :user_id, :voted_on ], unique: true
    add_index :votes, [ :round_id, :character_id ]

    create_table :round_results do |t|
      t.references :round, null: false, foreign_key: true
      t.references :character, null: false, foreign_key: true
      t.integer :votes_count, null: false, default: 0
      t.integer :outcome, null: false, default: 0  # survived / danger / eliminated / immune
      t.datetime :created_at, null: false
    end
    add_index :round_results, [ :round_id, :character_id ], unique: true

    # --- Planovi i naplata (entitlement sloj; provajder naplate dolazi kasnije kao adapter) --------
    create_table :plans do |t|
      t.string  :key, null: false                  # free / plus
      t.string  :name, null: false
      t.integer :daily_message_limit, null: false
      t.integer :max_active_chats, null: false
      t.boolean :memory, null: false, default: false
      t.boolean :top_tier_access, null: false, default: false
      t.boolean :alumni_access, null: false, default: false
      t.boolean :second_chance, null: false, default: false
      t.integer :price_cents, null: false, default: 0
      t.string  :currency, null: false, default: "EUR"
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :plans, :key, unique: true

    create_table :subscriptions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :plan, null: false, foreign_key: true
      t.integer  :status, null: false, default: 0  # active / cancelled / expired
      t.string   :source, null: false, default: "manual"   # manual (admin) / paddle / play / app_store
      t.string   :external_id
      t.datetime :starts_at, null: false
      t.datetime :ends_at
      t.timestamps
    end
    add_index :subscriptions, [ :user_id, :status ]

    # --- Trošak i kontrola (pravilo #1 ovog projekta) ----------------------------------------------
    create_table :usage_days do |t|
      t.references :user, null: false, foreign_key: true
      t.date    :day, null: false
      t.integer :messages_count, null: false, default: 0
      t.bigint  :prompt_tokens, null: false, default: 0
      t.bigint  :completion_tokens, null: false, default: 0
      t.decimal :cost_cents, precision: 12, scale: 6, null: false, default: 0
      t.timestamps
    end
    add_index :usage_days, [ :user_id, :day ], unique: true
    add_index :usage_days, :day

    # --- Bezbednost korisnika: događaji za pregled čoveka --------------------------------------------
    create_table :safety_events do |t|
      t.references :user, null: false, foreign_key: true
      t.references :conversation, foreign_key: true
      t.bigint  :message_id
      t.integer :kind, null: false                 # crisis / minor / abuse
      t.datetime :reviewed_at
      t.datetime :created_at, null: false
    end
    add_index :safety_events, [ :reviewed_at, :created_at ]

    # --- Admin i metrike ----------------------------------------------------------------------------
    create_table :audit_logs do |t|
      t.references :admin, null: false, foreign_key: { to_table: :users }
      t.string :action, null: false
      t.references :target, polymorphic: true
      t.string :reason
      t.jsonb  :metadata, null: false, default: {}
      t.datetime :created_at, null: false
    end

    # Dnevni ZBIROVI (Analytics::Track) — nikad korisnik, IP ni slobodan tekst
    create_table :metric_events do |t|
      t.string  :kind, null: false
      t.date    :day, null: false
      t.jsonb   :dimensions, null: false, default: {}
      t.integer :count, null: false, default: 0
    end
    add_index :metric_events, [ :kind, :day, :dimensions ], unique: true
  end
end
