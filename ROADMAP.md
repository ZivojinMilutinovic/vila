# ROADMAP — vila

**Šta je ovo.** Plan napred po fazama. Šta je urađeno i zašto stoji u `STANJE-PROJEKTA.md`; ovde se prati redosled.
Kad se stavka završi: ⬜ → ✅ + datum, detalji u STANJE. Nova ideja ide u fazu 3 ili „Ne radimo", ne u tekuću fazu.

**Oznake:** ✅ gotovo · 🔄 u toku · ⬜ nije počelo · 🧭 traži odluku osnivača · trud: **S** < 1 dan, **M** 2–4 dana, **L** nedelja+.

---

## Faza 0 — MVP radi lokalno (cilj: zatvorena beta za 100–300 ljudi)

| # | Stavka | Trud | Status |
|---|---|---|---|
| 0.1 | Prvi `bundle install` + `db:setup` + `rspec` na Macu; ispravke dok sve ne bude zeleno | S | ✅ 22.12.2026 |
| 0.2 | Ručni QA M1–M15 po QA-VODIC; nalazi → ispravke + specovi | M | ⬜ |
| 0.3 | Pravi LLM provajder (OpenRouter ključ, 2 modela), M16; podešavanje prompta po 5–10 razgovora | S | ⬜ |
| 0.4 | 30 likova: pravi generator slika kao `Images::Generators::<Fal/Replicate>` (referentni model, isto lice), ručno odobravanje | M | ⬜ |
| 0.5 | Reputacija korisnika: lik „prekida" posle grubosti (Ai::Safety abuse → reputation−, match `ended`); tek tada vratiti tu rečenicu u „How it works" | S | ⬜ |
| 0.5a | Paginacija chata (sad poslednjih 300 poruka) i N+1 u admin listama | S | ⬜ |
| 0.6 | Notifikacije: web push (match, odgovor lika, „tvoja favoritkinja je u bottom 3", sat pre eliminacije) | M | ⬜ |
| 0.7 | Deljive kartice (odbijanje, match, rezultat eliminacije) kao OG slike za TikTok/IG | M | ⬜ |
| 0.8 | Git repo, GitHub, CI zelen, Hetzner deploy (kopija koraka iz odvlasnika DEPLOY.md), domen za betu | M | 🔄 git ✅ 22.12.2026 |
| 0.9 | 🧭 TikTok test formata (20 klipova, 3 nedelje): go = klip > 100k i komentari biraju strane | — | ⬜ |

**Uslov za izlaz:** beta korisnici mogu ceo ciklus (swipe → chat → glasanje → eliminacija) bez učešća admina; D7 > 15 %,
> 40 % DAU glasa, 15+ poruka po aktivnom korisniku dnevno.

## Faza 1 — Naplata i krediti (posle 2–4 nedelje podataka)

| # | Stavka | Trud | Status |
|---|---|---|---|
| 1.1 | 🧭 Provajder naplate: odgovor Paddle/LS (18+ show sa AI likovima) ILI prodavnice (Capacitor + Google Play/App Store IAP) | — | ⬜ |
| 1.2 | `Billing::<Provider>` adapter → `Subscription` (webhook, istek, otkaz); Plus stranica sa pravom kupovinom | L | ⬜ |
| 1.3 | Krediti: `credit_ledger`, paketi; otključive slike (`character_photos.kind: unlockable`), glasovne poruke (TTS adapter) | L | ⬜ |
| 1.4 | Kolektivni imunitet (Kickstarter model: prag kredita, povraćaj ako se ne skupi, 1 nedeljno) | M | ⬜ |
| 1.5 | Statusna dobra: „top fan" bedž na profilu lika, ime u poruci zahvalnosti | S | ⬜ |
| 1.6 | Nedeljni limit potrošnje koji korisnik sam podešava; bez guilt-trip poruka (spec) | S | ⬜ |
| 1.7 | Pravna revizija Uslova/Privatnosti pre prve naplate; DOO | — | ⬜ |

## Faza 2 — Show kao mašina sadržaja

| # | Stavka | Trud | Status |
|---|---|---|---|
| 2.1 | Priče (stories) likova iz banke slika, „pitanje dana" na koje svi odgovaraju (1:N sadržaj) | M | ⬜ |
| 2.2 | Automatska drama između dva lika (LLM scenario), zajednica bira stranu | M | ⬜ |
| 2.3 | Inicirana poruka lika 1/dan (`Characters::Initiative`), posebno za likove u opasnosti | S | ⬜ |
| 2.4 | TikTok klip mašina: slika + TTS + titlovi (ffmpeg) iz admina | L | ⬜ |
| 2.5 | Sezone: finale, pobednica, novi cast; arhiva sezona | M | ⬜ |
| 2.6 | Muški cast (model je već polno neutralan — samo atributi i slike) | M | ⬜ |
| 2.7 | Admin 2FA (TOTP) prenos iz odvlasnika (`Auth::Totp`) | S | ⬜ |
| 2.8 | Automatska provera lica (InsightFace embeddings) u fabrici likova | M | ⬜ |

## Faza 3 — Rast

- Referral, drugi jezik kao posebna sezona, korisnički kreirani likovi (kreatorska ekonomija), native omotač (PWA →
  Capacitor), A/B cena pretplate.

## Ne radimo (odluke)

- NSFW/eksplicitan sadržaj — ne (distribucija, naplata, prodavnice).
- Plaćeno glasanje — ne (fer zajednica).
- Oglasi u aplikaciji — ne (ubijaju atmosferu, mizeran prihod).
- Treniranje modela na razgovorima korisnika — ne (Politika privatnosti).
