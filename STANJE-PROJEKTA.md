# STANJE PROJEKTA — vila

**Šta je ovo.** Živi dokument za povratak u projekat (za tebe, saradnika ili AI asistenta). Ažurira se na kraju svake
sesije. Poslednje ažuriranje: **22.12.2026 — PROJEKAT AKTIVIRAN: top model zamenjen (Claude Haiku 5.5), drugi rspec
zelen (101 primer), git repo napravljen; GitHub push čeka da repo `vila` postoji na github.com.**
Pre toga: **09.12.2026 — PREGLED POSLE PAUZE (v. blok ispod); plan nastavka je u dokumentu
„Vila — gde smo i šta dalje" (https://claude.ai/artifact/FrmSLtd2VjcCFLo46E45Qd).**
Pre toga: **07.10.2026 (veče) — PRVI RSPEC PROLAZ: 19 od 100 palo, svih 19 ispravljeno (v. blok
„PRVI RSPEC PROLAZ" ispod) + ručno otvorena runda živi po svom rasporedu (A49).**
Pre toga: **07.10.2026 (popodne) — ISPRAVKE POSLE NEZAVISNOG PREGLEDA KODA (v. blok „PREGLED KODA
07.10.2026" ispod): 5 blokirajućih, 8 logičkih, 10 srednjih i 15 sitnih stavki; 14 novih specova (A35–A48), M17–M20.**
Pre toga: **07.10.2026 — PRVA SESIJA: ceo MVP kostur isporučen (kod + specovi + dokumentacija), čeka prvi
`bundle install` i `bundle exec rspec` na Macu osnivača.**

## Registar odluka

| Datum | Odluka | Obrazloženje |
|---|---|---|
| 06.10.2026 | Format: nedeljni eliminacioni show sa AI takmičarkama (ne „dating app") | Sloj igre je diferencijacija prema Swipey/Candy; „dating" ne prolazi Meta oglase ni prodavnice; 1:N sadržaj (show) je jeftin, 1:1 (chat) se naplaćuje |
| 06.10.2026 | Bez eksplicitnog sadržaja (SFW, flert i romantika da) | TikTok/IG distribucija, procesor plaćanja, prodavnice; svesno odricanje od dela najplatežnijih |
| 06.10.2026 | Glasanje je uvek besplatno; imunitet (kasnije krediti) jedan nedeljno | Zajednica mora da bude velika i fer |
| 07.10.2026 | Rails MVP, web (PWA kasnije), kostur i proces identični odvlasnika | Najbrži put; infrastruktura, CI, deploy i dokumentacioni proces već postoje i rade |
| 07.10.2026 | Radno ime **vila**; brend i domen kasnije | Ime u kodu ostaje (module, baze, deploy); brend je zamena stringova u ~10 fajlova |
| 07.10.2026 | UI i likovi SAMO na engleskom; srpski se ne gura | Strano tržište; jeftini modeli pišu prirodan engleski, srpski sleng loše (= skuplji model); i18n ipak kroz `en.yml` |
| 07.10.2026 | Spoljni servisi kao adapteri sa Fake implementacijom + webmock u testu | Nijedan spec ne troši pare; provajder se menja bez izmene kontrolera |
| 07.10.2026 | Kontrola troška = pravilo #1 (tokeni i cena po poruci, dnevni limit plana, globalni dnevni plafon) | Jedina stavka koja može da pobegne bez plafona |
| 07.10.2026 | Naplata: entitlement sloj od starta (Plan/Subscription), plan u beti dodeljuje admin | Paddle izričito zabranjuje dating/18+ kategoriju; čeka se odgovor MoR-ova; Google Play merchant podržava Srbiju |
| 07.10.2026 | Likovi najmanje 21 (AGE_MIN), svaka slika prolazi čoveka | Bezbednosna margina iznad 18; punoletan izgled je apsolutna crvena linija |
| 07.10.2026 | Kriza → lik van uloge + resursi, bez modela; maloletnost → restrikcija naloga + pregled čoveka | Zakoni o companion aplikacijama (NY/CA), EU AI Act označavanje; i naša odluka nezavisno od zakona |
| 07.10.2026 | Memory (pamćenje) samo za Plus; sažetak na 20 poruka od poslednjeg | Plaćeni feature iz plana + manji prompt = jeftinije |
| 07.10.2026 | Chat realtime: Turbo Stream broadcast iz Sidekiq joba (ActionCable; Redis i u dev-u i u prod — async radi samo u jednom procesu) | Standardni Rails; `poll_controller` ostaje kao rezerva |
| 07.10.2026 | Bez `credentials.yml.enc`: `SECRET_KEY_BASE` iz ENV-a | Manje tajni u repou; Kamal već nosi ENV |

## ✅ Urađeno (sesija 1, 07.10.2026)

**Skelet (iz odvlasnika):** Rails 8.1.3 / Ruby 3.4.8, Postgres (bez PostGIS), Sidekiq + sidekiq-cron, Rack::Attack,
Sentry, Kamal/Hetzner (`config/deploy.yml`, `.kamal/secrets`, `bin/kamal`), R2 storage, CI (brakeman, bundler-audit,
importmap audit, rspec, rubocop), docker-compose na portovima 5434/6381/1026/8026, Dockerfile, engleske stranice
grešaka, ikona.

**Baza (1 migracija + ActiveStorage, `docs/er-dijagram.mermaid`):** users, seasons, rounds, characters,
character_photos, swipes, matches, conversations, messages, memories, votes, round_results, plans, subscriptions,
usage_days, safety_events, audit_logs, metric_events.

**Auth i onboarding:** email+lozinka (odvojene forme login/signup), Google OAuth (bez ključeva dugme se ne vidi),
reset lozinke (`generates_token_for`), sesija sa otiskom lozinke, 18+ kapija + Uslovi, vibe kviz (5 pitanja →
oznake), `require_player`.

**Igra:** deck (kartica, galerija, ← →), `Swipes::Record` + `Matching::Decide` (Jaccard preklapanje, izbirljivost,
reputacija, garancija posle 3 odbijanja, limit chatova → waiting), chat (Chat::SendMessage → CharacterReplyJob 2–7 s
→ Ai::Reply → Turbo Stream), prva poruka lika (CharacterOpenerJob), lista chatova, javni profili i cast, tabla showa
(rang po glasovima, bottom 3, odbrojavanje), glasanje 1/dan, nalog (nadimak, brisanje GDPR).

**AI sloj:** `Ai.provider` (Fake / OpenaiCompatible), `Ai::PromptBuilder` (karta lika + kontekst showa + afinitet +
pravila + sažetak), `Ai::Models` (standard/top po tier-u i planu, override), `Ai::Pricing` (tabela po modelu),
`Ai::Budget` (globalni dnevni plafon), `Ai::Safety` (kriza, maloletnost), `Memories::Summarize`.

**Show:** `Rounds::Scheduler/Open/Danger/Eliminate` (idempotentni), cron (pon 00:00, čet 12:00, ned 20:00), alumni
chat (Plus + afinitet ≥ 40), rezultati rundi, metrike (`Analytics::Track`).

**Likovi:** `Characters::Factory` (atributi → persona + 4 SVG placeholder slike), `Images::Generator` adapter,
odobravanje profila i slika u adminu, tier (top), imunitet, retire.

**Admin:** dashboard (trošak vs. budžet, 14 dana), likovi (lista, filteri, generisanje, forma, odobrenja),
sezone, runde (ručni koraci ciklusa), korisnici (plan, restrikcija, ban), safety events, uvid u chat sa razlogom,
audit log, Sidekiq UI.

**Specovi:** 15 fajlova, A1–A34 u TEST-PLAN.md (napisani, čekaju prvi prolaz).

**Dokumentacija:** CLAUDE.md, README-DEV.md, ROADMAP.md, TEST-PLAN.md, QA-VODIC.md, NALOZI.md, DEPLOY.md,
docs/er-dijagram.mermaid.

## PREGLED KODA 07.10.2026 (nezavisan pregled, 270 fajlova) — šta je ispravljeno

**Blokiralo pokretanje:** `config/sidekiq_schedule.yml` nije bio validan YAML (dvostruki navodnik u opisu) — Sidekiq bi pao
pri startu, bez odgovora likova i bez ciklusa; sad jednostruki navodnici + eksplicitna zona `Europe/Belgrade` u cron izrazu
(A47). Chat mehurići: klasa `chat` (kind poruke) sudarala se sa kontejnerom `.chat` — klase su sad `from-<role>` i
`kind-<kind>`, telo u `<span class="body">` (pre-wrap bez uvlačenja). Slike: ActiveStorage servira SVG kao attachment
(XSS zaštita), pa se placeholder nije prikazivao — Fake generator pravi PNG kroz `Images::Png` (čist Ruby, bez libvips-a;
A48). Dupli like davao 500 (`conversation: nil`) — `Swipes::Record` vraća postojeći chat; `Vote.cast!` guta i
`RecordInvalid` (A42).

**Logika igre:** `waiting` match nije imao prelaz u aktivan — `Matches::Promote` (posle zatvaranja chata, eliminacije,
Plus-a; `Match` after_commit) + ruta `DELETE /chat/:token` „Close chat" (A40). Prva runda sezone: svi novi = svi imuni =
nema eliminacije — imunitet samo kad vila nije prazna (A37). Admin „Open round now" posle eliminacije: nova runda odmah
(`Scheduler.next_round!`), novajlije ulaze u otvorenu rundu (`force: true`; A38). Trka u `CharacterReplyJob`:
`conversations.with_lock` + `messages.replies_to_id` (nova migracija) — poruka poslata usred generisanja dobija odgovor,
dupli job ne (A36). Eliminacija samo iz objavljenog bottom 3; `close_matches` ne pravi alumni od waiting matcha i
broadcastuje obaveštenja (A39).

**Bezbednost i AI:** `Ai::Safety` normalizuje pametne apostrofe, hvata kms/unalive/16yo/sixteen, a ne hvata „15 minutes
away", „12 hours into", „my sister is 16" (A44). Model `anthropic/claude-3.5-haiku` (OpenRouter ID sa tačkom); cena po
TRAŽENOM modelu kad provajder vrati drugo ime (A45). Modelu ide samo nadimak (`User#chat_name`), nikad deo emaila —
nadimak je obavezan na kvizu (A43). Prompt zabranjuje susrete i razmenu kontakta; alumni kontekst bez „dala ti je broj".
Obaveštenje „nije čovek" na početku chata i na 3 h (`Chat::Disclosure`; zakoni NY/CA; A35). Budžet važi i za opener i za
sažetak; prazan `AI_DAILY_BUDGET_CENTS=` = podrazumevano (A45).

**Srednje/sitno:** composer se ne zamenjuje posle slanja (tastatura na telefonu; tekst ostaje pri grešci); lokalno vreme
pregledača (`localtime_controller`); `URI::Error` u `safe_return_path`; generička poruka pri prijavi (A46); odobrenje lika
traži odobrenu sliku; AI bedž + status na cast kartici; admin ne može da obriše svoj nalog; `unrestrict` zatvara samo
događaje maloletnosti; razlog pauze na nalogu; copy bez neimplementiranih obećanja (reputacija ide u fazu 2) — umesto
brisanja obećanja implementirani „second chance" (Plus, 24 h) i „fan favourite samo sa Plus-om" (A41); `bin/ci` ima
rspec; `BUNDLE_WITHOUT=development:test`; DB pool = niti + 4 (ActionCable); lozinka ≤ 72; `last_active_at` pri igri;
mrtav JS iz odvlasnika uklonjen.

**Odbačeno iz pregleda:** Gemfile.lock/schema.rb (prvi `bundle install` + `db:migrate` + commit, kao i pre); cron
vremena (ispravna, zona sad i eksplicitna); 2FA za admin (ROADMAP 2.7); N+1 u adminu i paginacija chata (poslednjih 300
poruka za sad; ROADMAP); brisanje naloga smanjuje današnji zbir troška (zanemarljivo).

## PREGLED POSLE PAUZE 09.12.2026

- 22.12.2026: drugi rspec zelen (101 primer, 0 palih); `git init` + prvi commit (autor kao u odvlasnika); remote
  `origin` = github.com/ZivojinMilutinovic/vila — prvi push je odbijen dok repo ne postoji na GitHub-u.
- Od 07.10.2026 nijedan fajl nije menjan. Drugi `bundle exec rspec` (posle ispravki 19 padova) NIJE pušten —
  `log/test.log` je iz prvog prolaza. Očekivano: 101 primer, 0 palih.
- Folder NIJE git repo (nema `.git`, nema rezervne kopije) → prvo `git init` + privatni GitHub repo.
- `anthropic/claude-3.5-haiku` (top model) Anthropic je penzionisao 19.02.2026 → zameniti u `app/services/ai/models.rb`,
  `config/deploy.yml`, `.env.example`, `.env.production.example`, `README-DEV.md`, `spec/requests/cost_guard_spec.rb:94`
  i dodati cenu u `Ai::Pricing`. Kandidati na OpenRouter-u (09.12.2026, $ za 1M tokena ulaz/izlaz):
  `anthropic/claude-haiku-5.5` 0,10/0,50 (izašao 07.10.2026), `anthropic/claude-haiku-4.5` 1,00/5,00.
- 22.12.2026: model zamenjen — `DEFAULT_TOP` i podrazumevani `AI_MODEL_TOP` (deploy.yml, README-DEV, `.env*.example`)
  su `anthropic/claude-haiku-5.5`, cena 0,10/0,50 u `Ai::Pricing`, spec A45 ažuriran. Standardni model ostaje
  `openai/gpt-4o-mini` (sad skuplji od top-a) dok poređenje modela (ROADMAP 0.3) ne odluči podelu na nivoe.
- Predlog redosleda (čeka osnivača): pre novog koda TikTok test formata (ROADMAP 0.9, 3 nedelje, lista čekanja u bio-u).
  Kapija: klip ≥ 100.000 pregleda + ≥ 300 prijava → beta; nijedan klip preko 10.000 i < 50 prijava → parkirati.
- Nove stavke pre bete (van ROADMAP-a): lista čekanja + pozivni kodovi; izveštaj zadržavanja D1/D7 (današnje metrike su
  anonimni dnevni zbirovi, D7 iz njih ne može); mejl podsetnici (web push na iPhone-u samo uz instaliran PWA).

## PRVI RSPEC PROLAZ 07.10.2026 (veče) — 100 primera, 19 palo → ispravljeno

Osam uzroka: pet u kodu (16 padova), tri u specovima (3 pada).

**Kod:**
- `Ai::Providers::Fake#chat` (12 padova — svaki spec koji prolazi kroz odgovor lika, prvu poruku ili sažetak; A26):
  `messages.sum { … }` sabira stringove, a Rubyjev `Array#sum` kreće od 0 → `TypeError`. Sad `map { … }.join`. Pravi
  provajder nije bio pogođen, ali ni dev bez `AI_API_KEY` ne bi dobijao odgovore likova.
- `Season#activate!` (A22): `statuses[:finished]` iz instance → `NameError`, aktiviranje sezone u adminu je padalo (500).
  Sad `Season.statuses`.
- `Match` after_commit (A19): pri PRAVLJENJU je `status_before_last_save` podrazumevana vrednost kolone („active"), pa je
  match napravljen kao `waiting` odmah puštao sam sebe kad korisnik ima mesta (Plus). Sad `on: :update`.
- `Rounds::Eliminate` (A37): sa dve takmičarke i `eliminations_count` 2 ispadale su obe — prazna vila. Sad bar jedna
  ostaje (`max_eliminations`).
- `Rounds::Open` sa `force` (A38): drugi klik na „Open round now" pravio je JOŠ JEDNU rundu (runda se tražila po
  ponedeljku, a ručna počinje bilo kad) i zatvarao prvu. Sad se prvo gleda runda u toku (`live_round`).

**Specovi (kod je bio ispravan):**
- `matches_spec` (A40): tražio je da ime zatvorenog lika ne postoji na /matches, a potvrda „Chat with Alpha closed." ga
  s pravom sadrži → sad proverava da nema tokena (reda) tog chata.
- `cost_guard_spec` „probijen budžet" (A12): `messages.count` broji i obaveštenje „AI" (Chat::Disclosure) → `from_user`.
- `cost_guard_spec` „novi dan" (A12): 100_000 c iz prvog bloka bili su DANAS, pa je drugi blok sam sebi probio plafon →
  `travel 1.day`.

**Usput nađeno i ispravljeno (A49):** runda iz „Open round now" nije živela po svom rasporedu. Cron u ponedeljak bi je
zatvorio posle par sati i napravio duplikat (novajlije bi izgubile imunitet, glasovi iz tih sati ostali u zatvorenoj), a
nedeljna cron eliminacija bi izbacila rundu otvorenu posle četvrtka nedelju dana ranije, bez objave bottom 3. Sad cron u
ponedeljak rundu u toku ne zatvara (samo uvodi novajlije), a Danger/Elimination jobovi rade samo kad je stiglo vreme TE
runde (admin dugmad i dalje odmah). Runda kojoj je eliminacija prošla, a job pao, i dalje se zatvara bez eliminacije.

**Propust pregleda:** nezavisni pregled koda (blok ispod) nije uhvatio `Array#sum`, `statuses` ni zagađenje u
`cost_guard_spec` — sve troje vidi tek pravi rspec, ne čitanje.

## ⚠ Otvoreno / rizici

- ✅ Drugi `bundle exec rspec` 22.12.2026: zelen (101 primer, 0 palih); A1–A49 u TEST-PLAN-u → ✅. Prvi prolaz
  (07.10.2026) je imao 19 padova — uzroci u bloku „PRVI RSPEC PROLAZ".
- `db/schema.rb` je napisan ručno — `bin/rails db:migrate` ga regeneriše; commitovati regenerisan.
- Google prijava nije pokrivena specom (treba `stub_google` iz odvlasnika kad se uključe ključevi).
- Reputacija korisnika (`users.reputation`) postoji u modelu, ali je ništa još ne menja (lik koji „prekida" zbog
  ponašanja — faza 2).
- Pravi generator slika (fal.ai/Replicate) i provera lica (InsightFace) — faza 2; do tada ručno odobravanje.
- Pravni tekstovi su v0.1 nacrt (engleski, GDPR); pravna revizija pre prve naplate.
- Paddle AUP izričito zabranjuje dating i 18+ sadržaj → MoR je neizvestan; Google Play merchant podržava Srbiju.
  Plan naplate: prodavnice (Capacitor + IAP) posle bete; do tada ručni plan.

## Kako se vraća u rad

1. `README-DEV.md` → okruženje. 2. `CLAUDE.md` → pravila i mapa. 3. `ROADMAP.md` → šta je sledeće. 4. Ovaj fajl →
zašto je nešto ovako.
