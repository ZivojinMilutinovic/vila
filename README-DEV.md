# vila — dev uputstvo

Nedeljni show sa AI takmičarkama (swipe → chat → glasanje → eliminacija nedeljom). Rails 8.1 + PostgreSQL +
Sidekiq/Redis + Turbo/Stimulus. Kostur i proces su preuzeti iz `../odvlasnika` — ako nešto ovde ne piše, tamo piše.

**Produkcija:** `DEPLOY.md` (Kamal → Hetzner), `NALOZI.md` (gde je koja tajna).

## Prvo pokretanje

```bash
# 0. libvips (ActiveStorage varijante — i placeholderi idu kroz varijantu) — jednom:
brew install vips

# 1. Baza + Redis + Mailpit — portovi 5434/6381/1026/8026 NAMERNO (odvlasnika drži 5433/6380/1025/8025)
docker compose up -d

# 2. Gemovi (Gemfile.lock je iz odvlasnika; bundler ga doteruje — dodaje webmock, skida PostGIS/vips)
bundle install

# 3. Baza + seed (admin, planovi, sezona 1, 12 likova sa placeholder slikama, otvorena runda)
bin/rails db:create db:migrate db:seed

# 4. Testovi — SVE mora biti zeleno
bundle exec rspec

# 5. Server (terminal 1) i Sidekiq (terminal 2 — bez njega likovi NE odgovaraju)
bin/rails server
bundle exec sidekiq
```

Otvori http://localhost:3000 · admin: http://localhost:3000/admin (`admin@vila.local` / `password123`) ·
Sidekiq UI: /admin/sidekiq (samo admin).

Prvi put će `bin/rails db:migrate` prepisati `db/schema.rb` (fajl je napisan ručno, Rails ga regeneriše) — to je
očekivano, commituj ga.

## AI provajder

Bez `AI_API_KEY` u `.env` radi **Fake** provajder: odgovori su deterministični, košta 0, a tokeni i cena se ipak
računaju (admin tabla pokazuje šta BI koštalo). Ceo proizvod se klikće i testira bez ijednog pravog poziva.

Pravi provajder (OpenRouter ili bilo koji OpenAI-kompatibilan API) — u `.env`:

```
AI_API_KEY=sk-or-...
AI_API_BASE=https://openrouter.ai/api/v1
AI_MODEL_STANDARD=openai/gpt-4o-mini
AI_MODEL_TOP=anthropic/claude-haiku-5.5
AI_DAILY_BUDGET_CENTS=2000
```

Posle promene `.env` restartuj i server i Sidekiq (odgovor lika računa RADNIK). Test okruženje je uvek Fake —
`webmock` obara svaki pravi HTTP poziv u specu.

## Slike likova

`Images::Generator` je adapter. U dev-u i testu radi `Images::Generators::Fake` (PNG placeholder: gradijent + krug, čist
Ruby kroz `Images::Png` — SVG se kroz ActiveStorage ne prikazuje u <img>).
Pravi generator (fal.ai / Replicate, referentni model koji drži isto lice) se dodaje kao nova klasa sa istim
ugovorom (`generate(character, scene:, seed:) -> Blob`). Svaka slika prolazi odobrenje u adminu.

## Nedeljni ciklus u dev-u

Cron (`config/sidekiq_schedule.yml`) radi samo dok Sidekiq radi. Za QA sve ide ručno iz admina → Rounds:
„Open round now" (ponedeljak; posle eliminacije u istoj nedelji pravi NOVU rundu odmah, a u otvorenu rundu uvodi
novoodobrene likove), „Announce bottom 3 now" (četvrtak), „Run elimination now" (nedelja — samo iz bottom 3). Isti
servisi kao cron (`Rounds::Open/Danger/Eliminate`), idempotentni. U prvoj rundi sezone niko nema imunitet (vila je
bila prazna); od druge runde novajlije su zaštićene prvu nedelju.

## Email u lokalu

Jedini mejl za sada je reset lozinke. U dev-u link stoji i u žutoj traci na ekranu i u `log/development.log`
(`[EMAIL][DEV]`). Pravi SMTP put: `docker compose up -d mailpit`, pa `SMTP_ADDRESS=127.0.0.1 SMTP_PORT=1026` za
server i Sidekiq; sanduče na http://localhost:8026. Obavezno `127.0.0.1`, ne `localhost` (IPv6 zamka na macOS-u).

## Napomene

- Rate limiti su u developmentu 10× veći (`Rack::Attack::MULTIPLIER`).
- Dnevni limit poruka (free 20, Plus 250) i globalni budžet se broje po danu u zoni `Belgrade`.
- Plan korisniku u beti dodeljuje admin (Users → Grant plan). Naplata dolazi kao adapter (ROADMAP).
