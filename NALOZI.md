# NALOZI — vila (mapa servisa i tajni: GDE je šta)

**Nikad ne upisivati vrednost tajne u ovaj fajl.** Vrednosti su u menadžeru lozinki osnivača i u `.env` /
`.env.production` (oba u .gitignore). Ovde piše samo koji nalog postoji, ko ga drži i koji ENV ključ čita.

| Servis | Čemu služi | ENV ključ(evi) | Status |
|---|---|---|---|
| OpenRouter (ili drugi OpenAI-kompatibilan API) | odgovori likova | `AI_API_KEY`, `AI_API_BASE`, `AI_MODEL_STANDARD`, `AI_MODEL_TOP` | ⬜ nalog i ključ |
| fal.ai / Replicate | generisanje slika likova (faza 0.4) | `IMAGE_API_KEY`, `IMAGE_API_BASE` | ⬜ |
| Google Cloud (OAuth klijent) | prijava Google nalogom | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | ⬜ (redirect: `/auth/google_oauth2/callback`) |
| Resend | mejl (reset lozinke, admin izveštaj) | `SMTP_PASSWORD`, `MAIL_FROM`, `SMTP_*` | ⬜ domen čeka brend |
| Hetzner | server (CPX, Nürnberg), kao odvlasnika | `KAMAL_SERVER_IP` | ⬜ |
| Docker Hub | registry slike `<user>/vila` | `KAMAL_REGISTRY_USERNAME`, `KAMAL_REGISTRY_PASSWORD` | ⬜ |
| Cloudflare R2 | slike likova u produkciji (EU) | `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET`, `R2_JURISDICTION` | ⬜ bucket `vila-prod` |
| Sentry (EU region) | greške u produkciji, bez PII | `SENTRY_DSN` | ⬜ |
| Rails tajna | sesije, potpisi tokena (umesto master.key) | `SECRET_KEY_BASE` (`openssl rand -hex 64`, JEDNOM) | ⬜ |
| Postgres (Kamal accessory) | baza | `POSTGRES_PASSWORD` → `DATABASE_URL` (sastavlja .kamal/secrets) | ⬜ |
| Admin nalog | prvi boot (seeds) | `ADMIN_EMAIL`, `ADMIN_PASSWORD` (12+ znakova) | ⬜ |
| Budžet | globalni dnevni plafon troška modela | `AI_DAILY_BUDGET_CENTS` (podrazumevano 2000) | — |
| Google Play / Apple developer | naplata kroz prodavnice (faza 1) | — | ⬜ otvoriti nalog (odobrenja traju) |
| Paddle / Lemon Squeezy | MoR za web naplatu — upit o kategoriji | — | ⬜ upit poslat? |

## Promena ključa

- `SECRET_KEY_BASE`: menja se samo uz izbacivanje svih sesija (korisnici se ponovo prijavljuju) — ne rotirati bez razloga.
- `AI_API_KEY`: slobodno; restartovati server i Sidekiq.
