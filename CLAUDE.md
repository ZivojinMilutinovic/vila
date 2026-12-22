# CLAUDE.md — vila

Nedeljni „rijaliti" sa AI takmičarkama: korisnik swipe-uje, chatuje (LLM) i glasa; nedeljom u 20 h najslabije po
glasovima ispadaju. Radno ime **vila** (brend se bira kasnije; ime u kodu ostaje). Tržište: englesko govorno,
UI SAMO na engleskom (odluka osnivača 07.10.2026). Solo osnivač + AI asistent kao CTO. Kod na engleskom,
komentari i dokumentacija na srpskom. Kostur, proces i pravila preuzeti iz projekta `odvlasnika`.

**Status:** 🔄 **MVP u izgradnji, aktiviran 22.12.2026** — drugi `bundle exec rspec` zelen (101 primer, posle ispravki 19
padova iz oktobra); git repo napravljen, privatni GitHub repo `vila` u toku. Sandbox nema pristup rubygems-u — specove
pušta osnivač. Sledeće: TikTok test formata (ROADMAP 0.9), plan u dokumentu „Vila — gde smo i šta dalje". Dalje: ROADMAP.md.

**PRAVILO PROCESA (preuzeto iz odvlasnika):** svaki novi feature u ISTOJ sesiji dobija: (1) RSpec test, (2) red u
TEST-PLAN.md, (3) korak u QA-VODIC.md. Bez izuzetka.

## Dokumentacija (čitaj po potrebi, ovim redom)

- `STANJE-PROJEKTA.md` — ŠTA je urađeno / nije / kasnije, registar odluka. AŽURIRAJ na kraju svake sesije.
- `ROADMAP.md` — plan napred po fazama (MVP → beta → krediti → prodavnice).
- `TEST-PLAN.md` — automatski (A*) i ručni (M*) test slučajevi sa statusima.
- `QA-VODIC.md` — klik-po-klik uputstvo za ručno testiranje.
- `README-DEV.md` — pokretanje okruženja (portovi 5434/6381 — NE kao odvlasnika).
- `NALOZI.md` — mapa servisa i tajni (GDE je šta; vrednosti NIKAD ovde).
- `docs/er-dijagram.mermaid` — šema baze.
- `DEPLOY.md` — Kamal/Hetzner (isti obrazac kao odvlasnika).

## Komande

```bash
docker compose up -d        # Postgres 5434, Redis 6381, Mailpit 1026/8026 (namerno drugi portovi od odvlasnika!)
bin/rails db:create db:migrate db:seed   # seed: admin@vila.local / password123, sezona 1, 12 likova u vili
bin/rails s                 # + u drugom terminalu: bundle exec sidekiq (odgovori likova, cron)
bundle exec rspec           # SVE mora biti zeleno pre commita
```

Bez `AI_API_KEY` u `.env` radi `Ai::Providers::Fake` (deterministični odgovori, nula troška) — ceo tok se testira
bez ijednog pravog poziva. Sa ključem: OpenRouter (ili bilo koji OpenAI-kompatibilan API).

## NEPREGOVARLJIVA PRAVILA (krše se = kritičan bug)

1. **Trošak modela se MERI, ne procenjuje, i ima plafon.** Svaka poruka lika nosi `prompt_tokens`,
   `completion_tokens`, `cost_cents`, `model`, `provider` (`Ai::Reply`). Dnevni zbir po korisniku je `usage_days`
   (`UsageDay.bump!`, atomično). Dnevni limit poruka po planu (`Usage::Meter`) i globalni dnevni plafon
   (`Ai::Budget`, `AI_DAILY_BUDGET_CENTS`) se proveravaju PRE svakog upisa u `Chat::SendMessage`. Čuva ih
   `spec/requests/cost_guard_spec.rb` — ne sme da padne. Nov poziv modelu = ide kroz `Ai.provider.chat` i upisuje
   trošak; nikad direktan HTTP.
2. **Spoljni servisi su adapteri sa Fake implementacijom.** LLM (`Ai::Providers::*`), slike (`Images::Generators::*`),
   kasnije naplata. Test je UVEK Fake (`Ai.provider` to garantuje), a `webmock` obara svaki pravi HTTP poziv u
   specu. Nov provajder = nova klasa sa istim ugovorom, nijedan kontroler se ne menja.
3. **Bezbednost korisnika pre modela** (`Ai::Safety`, `Chat::SendMessage`): krizna izjava → lik izlazi iz uloge i
   daje resurse, model se NE zove, `SafetyEvent` za pregled čoveka; izjava o maloletnosti → nalog `restricted`
   (chat i swipe staju), pregled čoveka, admin vraća (`unrestrict`). Šabloni su namerno uski — nova fraza = nov
   red u `Ai::Safety` + primer u `safety_spec`.
4. **AI je označen svuda i nikad ne traži pare ni kontakt.** Bedž „AI" na kartici, profilu i u chatu (`ai_badge`),
   sistemsko obaveštenje na početku chata i na 3 h (`Chat::Disclosure`), strana /about-ai, rečenica u registraciji.
   System prompt (`Ai::PromptBuilder::RULES`): bez eksplicitnog sadržaja, lik sme da moli za glas, NIKAD „kupi/plati",
   NIKAD susret ni razmena broja/adrese/naloga, priznaje da je AI kad se iskreno pita. Modelu ide samo nadimak
   (`User#chat_name`), nikad email. Glasanje se nikad ne naplaćuje. U marketingu nema reči „dating" (`pages_spec`).
5. **18+ kapija i Uslovi su JEDNA radnja** (`users.age_confirmed_at` + `terms_version/terms_accepted_at`):
   email registracija na formi, Google nalog na /welcome. Bez nje nema swipe-a, chata ni glasanja
   (`require_player`). Likovi su najmanje `Character::AGE_MIN` (21) godinu i svaka slika prolazi čoveka
   (`character_photos.approved_at`) — punoletan izgled, SFW, isto lice.
6. **Privatni resursi u URL-u nose token** (`Conversation` — `has_secure_token`, `to_param`), javni (lik) čitljiv ID.
   Treće lice dobija 404, ne 403. Admin otvara tuđ chat SAMO sa razlogom (`AuditLog` traži `reason` za
   `conversation.read`); svaki admin potez kroz `audit!`.
7. **Zero-build:** importmap + čist CSS + Stimulus. Bez Tailwind/React/node builda bez odluke osnivača.
8. **Nedeljni ciklus je idempotentan i ide SAMO kroz `Rounds::*`** (Open/Danger/Eliminate; cron u
   `config/sidekiq_schedule.yml`, ručno iz admina). Vreme u `config.time_zone = "Belgrade"`. Eliminacija nikad
   „usput": zatvaranje stare runde pri otvaranju nove ne eliminiše.
9. **Planovi su entitlement sloj, ne naplata.** `Plan`/`Subscription` postoje od prve migracije; u MVP-u plan
   dodeljuje admin (`grant_plan`). Provajder naplate (Paddle / Google Play / App Store) dolazi kao adapter koji
   pravi `Subscription` — limiti i feature-i se čitaju samo iz `user.plan`.
10. **Git commit NE raditi iz sandbox-a** — commit radi osnivač lokalno (kao u odvlasnika).

## Arhitektura (mapa za snalaženje)

- Moduli: kontroleri javni u korenu + `admin/`; servisi u `app/services/<modul>/`:
  `ai` (provider, prompt_builder, reply, safety, pricing, budget, models), `chat` (send_message, broadcast),
  `matching` (decide), `swipes` (record), `rounds` (scheduler, open, danger, eliminate), `characters`
  (attributes, factory), `images` (generator + generators/fake), `memory` (summarize), `usage` (meter),
  `analytics` (track), `accounts` (deleter), `retention` (purger).
- Chat tok: `MessagesController` → `Chat::SendMessage` (provere, upis, bezbednost) → `CharacterReplyJob.perform_in(2–7 s)`
  (with_lock po razgovoru; `Chat::Disclosure.renew!` na 3 h)
  → `Ai::Reply` (PromptBuilder → provider → poruka + trošak) → `Chat::Broadcast` (Turbo Stream u `#messages` preko ActionCable-a — Redis i u dev-u, jer broadcast ide iz Sidekiq procesa;
  gasi `#typing`). Prva poruka posle match-a: `CharacterOpenerJob` (kind `opener`). Pamćenje: `Memories::Summarize`
  na svakih 20 poruka priče, samo plan sa `memory`.
- Match: `Swipes::Record` → `Matching::Decide` (osnova 0.35 + 0.45×Jaccard(vibe oznake, interesi lika) −
  0.08×(izbirljivost−3) + reputacija; garancija posle 3 odbijanja; `rng` ubrizgan za specove) → `Match` +
  `Conversation`; preko limita chatova plana → `waiting` (upsell).
- Show: `Season` (jedna aktivna) → `Round` (nedelja: starts_at pon 00:00, danger_at čet 12:00, elimination_at ned
  20:00) → `Vote` (1 dnevno po korisniku, `votes.user_id+voted_on` unique) → `RoundResult`. Likovi: draft →
  incoming (odobren) → active (uđe ponedeljkom, imunitet prve nedelje `immune_round_id`) → danger (bottom 3) →
  eliminated (chat read_only, ili alumni za Plus + afinitet ≥ 40) / retired (admin).
- Likovi: `Characters::Factory` sastavlja kartu (`characters.persona` jsonb: traits, writing_style, interests iz
  `Vibe::TAGS`, dislikes, red_flags, backstory) iz `Characters::Attributes` lista + slike kroz `Images::Generator`
  (Fake = SVG placeholder). Model po liku: `Ai::Models.for(character, user)` — top tier + plan sa
  `top_tier_access` → `AI_MODEL_TOP`, inače `AI_MODEL_STANDARD`; `model_override` pobeđuje.
- Auth: email+lozinka (odvojene forme login/signup), Google (OmniAuth, POST request faza), reset lozinke
  (`generates_token_for`), sesija = `User.for_session` (ban odmah, otisak lozinke). Onboarding: `Vibe::QUESTIONS`
  (5 pitanja → oznake) + 18+ za Google naloge.
- Metrike: `Analytics::Track` (dnevni ZBIROVI bez identiteta; zatvoren skup dimenzija) — signup, swipe, match,
  message, vote, elimination, subscription. Admin „Dashboard" čita `usage_days` (trošak vs. budžet).
- Stimulus: `chat` (skrol, Enter šalje, prazni polje posle uspeha), `countdown` (do eliminacije), `swipe` (← →),
  `gallery` (slike na kartici), `localtime` (vreme u zoni pregledača), `menu`.
- Match preko limita: `waiting` → `Matches::Promote` (zatvaranje chata `DELETE /chat/:token`, eliminacija, Plus) ga
  aktivira i šalje prvu poruku. Top likovi (`tier: top`) daju match samo planu sa `top_tier_access` (like se beleži kao
  `locked`); `second_chance` plan vraća u deck like koji nije prošao posle 24 h (top odmah) — `Character.deck_for`.
- CSP samo prijava (`/csp-report`), Rack::Attack limiti (login, signup, poruke, swipe), Sentry bez PII
  (`SentryScrub`), `filter_parameters` maskira `body`, `email`, `nickname`, `vibe`.

## Poznate zamke

- Ruby 3.4 lokalno (`.ruby-version` 3.4.8), Rails 8.1.3 — isti kao odvlasnika; `Gemfile.lock` je preuzet odatle i
  bundler ga doteruje pri prvom `bundle install` (webmock dodat, PostGIS/vips/csv/rails-i18n uklonjeni).
- `config/credentials.yml.enc` NE postoji namerno: produkcija čita `SECRET_KEY_BASE` iz ENV-a (`.kamal/secrets`),
  dev/test generišu `tmp/local_secret.txt` sami. `bin/rails credentials:edit` nije potreban.
- Sidekiq 8: test API je `Sidekiq.testing!(:fake)`; jobovi su `include Sidekiq::Job` (ne ActiveJob), u specu
  `Job.jobs.size` / `Job.drain`. Mejlovi idu ActiveJob-om (`MailerDeliveryJob`, test adapter → `enqueued_jobs`).
- Request specovi: `show_exceptions = :rescuable` — 404 se proverava kao `have_http_status(:not_found)`.
- `case/when` u ERB izbegavamo (if/elsif) — prazan tekst između `case` i `when` je sintaksna greška.
- `enum :role` na `Message` ima `scopes: false` (`system`/`user` bi senčili Kernel/asocijacije) — koristi
  `from_user` / `from_character`.
- `Memories::Summarize.due?` gleda broj poruka OD POSLEDNJEG sažetka (`memories.upto_message_id`), ne „deljivo sa 20".
- `config/sidekiq_schedule.yml`: opisi u JEDNOSTRUKIM navodnicima (dvostruki u tekstu lome YAML i obaraju Sidekiq pri startu —
  07.10.2026); spec A47 to čuva. Cron izrazi nose zonu `Europe/Belgrade`.
- ActiveStorage servira SVG kao attachment (`content_types_to_serve_as_binary`) — `<img>` ga ne prikazuje. Placeholderi su
  PNG (`Images::Png`), prave fotografije PNG/JPG kroz varijante (`photo_src`). libvips je obavezan u dev-u za varijante.
- Klase poruka u chatu su `from-<role>` / `kind-<kind>` — gola vrednost `chat` se sudara sa kontejnerom `.chat`.
- `CharacterReplyJob` drži `conversations.with_lock` dok model generiše (do 40 s): nikakav drugi posao ne sme da uzima
  tu bravu usput. `messages.replies_to_id` kaže na koju korisničku poruku je odgovoreno.
- Prva runda sezone: vila prazna = bez imuniteta (`Rounds::Open.intake!`), inače nema eliminacije cele nedelje.
- Vila se nikad ne prazni: `Rounds::Eliminate.max_eliminations` ostavlja bar jednu takmičarku.
- Runda iz „Open round now" (`Scheduler.next_round!`) ne počinje u ponedeljak: `Rounds::Open` je prepoznaje kroz
  `season.current_round` (cron je ne zatvara dok joj ne prođe eliminacija, samo uvodi novajlije), a Danger/Elimination
  jobovi rade samo kad je stiglo vreme TE runde. Admin dugmad zovu servise direktno, bez provere vremena.
- Ruby/Rails sitnice koje je uhvatio tek pravi rspec: zbir stringova je `join`, ne `sum` (Rubyjev `Array#sum` kreće od 0);
  enum mape (`statuses`, `roles`…) su metode KLASE (`Season.statuses`); `after_commit` sa uslovom na `*_before_last_save`
  pri create-u vidi PODRAZUMEVANU vrednost kolone → `on: :update`.
- Svaki chat počinje sistemskim obaveštenjem (`Chat::Disclosure`, provider `disclosure`): brojanja poruka u specovima idu
  kroz `messages.story` / `from_user` / `from_character`, ne `messages.count`.
- Rack::Attack u testu ima NullStore (spec/support/rack_attack.rb); `rate_limit_spec` podmeće MemoryStore.
- Planovi su podaci: `Plan.ensure_defaults!` ide u `before(:each)` (transakcione fixture ih vraćaju).
- Google specovi zahtevaju `stub_google` — još ne postoje; kad se pišu, preuzeti `spec/support/google_auth_helpers.rb`
  iz odvlasnika (OmniAuth test mod uzima identitet iz `mock_auth`).

## Proces rada sa osnivačem

Osnivač testira ručno po QA-VODIC i prijavljuje nalaze; asistent analizira (bug ili očekivano?), ispravlja, dopunjuje
specove i AŽURIRA STANJE-PROJEKTA.md + TEST-PLAN.md. Registar odluka je u STANJE-PROJEKTA.md — izmene ključnih odluka
OBAVEZNO sa datumom i obrazloženjem. Kapije van koda: Paddle/Lemon Squeezy odgovor o kategoriji (18+ show sa AI
likovima), Google Play + Apple developer nalozi, finalni brend i domen, pravna revizija pre prve naplate.
