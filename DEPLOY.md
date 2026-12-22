# DEPLOY — vila (Kamal 2 → Hetzner)

Isti obrazac kao `../odvlasnika/DEPLOY.md` (tamo su detaljni koraci, troubleshooting i redosled otvaranja naloga).
Ovde samo razlike:

- Servis se zove `vila`: slika `<docker-hub-user>/vila`, kontejneri `vila-web`, `vila-job`, `vila-db`, `vila-redis`.
- Baza je običan `postgres:16-alpine` (bez PostGIS-a).
- Nema `RAILS_MASTER_KEY`: tajna je `SECRET_KEY_BASE` u `.env.production` (`openssl rand -hex 64`, jednom).
- Dodatni ENV: `AI_API_KEY`, `AI_API_BASE`, `AI_MODEL_STANDARD`, `AI_MODEL_TOP`, `AI_DAILY_BUDGET_CENTS`,
  `IMAGE_API_KEY`, `IMAGE_API_BASE` (v. `.env.production.example`).
- Sidekiq radi kao `job` server (cron ciklus showa) — bez njega nema odgovora likova ni eliminacija.

## Komande

```bash
cp .env.production.example .env.production   # popuni (NALOZI.md kaže gde je šta)
bin/kamal setup            # prvi put: accessories (db, redis) + prvi deploy
bin/kamal deploy           # svaki sledeći put
bin/kamal console          # rails console na serveru
bin/kamal logs             # logovi
bin/kamal app exec --reuse "bin/rails db:seed"   # admin nalog iz ENV-a (prvi boot to radi sam kroz db:prepare)
```

Posle prvog deploy-a: `ADMIN_PASSWORD` obrisati iz `.env.production`.
