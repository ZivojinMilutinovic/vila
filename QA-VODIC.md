# QA VODIČ — vila (klik-po-klik)

Vodič za ručno testiranje. Svaki test: **gde si → šta klikneš → šta MORA da se desi.** Ako se desi bilo šta drugo — bug:
zapiši broj testa, šta si uradio i šta si dobio (šablon na dnu).

## 0. PRIPREMA

1. Terminal u folderu projekta:
   ```bash
   docker compose up -d                       # proveri: docker ps → db, redis, mailpit
   bin/rails db:create db:migrate db:seed     # prvi put; posle samo db:migrate
   bin/rails s                                # OSTAVI da radi
   ```
2. DRUGI tab: `bundle exec sidekiq` — OSTAVI da radi (bez njega likovi NE odgovaraju i cron ne radi).
3. Browser: http://localhost:3000 — bez `.env` ključa radi Fake AI (odgovori su šablonski, to je očekivano).
4. Nalozi: ADMIN `admin@vila.local` / `password123` (seed). Korisnike praviš usput (npr. `tester1@test.com` / `password123`).
5. Dva korisnika istovremeno: normalan + Incognito prozor.

## M1 — Seed i prvo pokretanje
1. Otvori `/show` → tabla pokazuje **Season 1**, „Round 1 is live", odbrojavanje do nedelje 20:00, 12 likova sa 0 glasova.
2. Otvori `/cast` → 12 kartica sa placeholder slikama (gradijent sa svetlim krugom, PNG) i bedžom AI na svakoj.
3. Prijavi se kao admin → `/admin`: Dashboard sa brojevima (0 poruka), „in the villa: 12", provider: **fake**.

## M2 — Registracija i kviz
1. Odjavi se. `/signup` → unesi email i lozinku, NE štikliraj 18+ → „Create account" → ostaje na /signup, crvena poruka o 18+.
2. Štikliraj → nalog nastaje → stižeš na **/welcome** (kviz).
3. Pošalji kviz sa 4 od 5 odgovora → poruka „Answer all five questions."
4. Popuni svih 5 BEZ nadimka → poruka „Pick a name for the cast to call you." Sa nadimkom → stižeš na **/swipe** sa karticom lika.
5. Proveri: `/matches` prazan sa „No chats yet".

## M3 — Deck
1. Na kartici tapni desnu/levu polovinu slike → slike se menjaju, tačkice gore prate.
2. Pritisni → na tastaturi → like (ili ←, pass). Posle svakog swipe-a nova kartica; rezultat iznad kartice („Not this time" / „It's a match").
3. Posle 12 swipe-ova → ekran „You've met everyone in the villa" sa linkovima.
4. Novi korisnik: posle 3 like-a bez match-a 4. like sigurno daje match (garancija).

## M4 — Match i prva poruka
1. Kad dobiješ „It's a match" → „Open the chat" → chat sa likom, AI bedž u zaglavlju i sistemska poruka „X is an AI character, not a real person…" kao prva u chatu.
2. U roku od par sekundi stiže PRVA poruka lika sama (Sidekiq!). Ako ne stigne: proveri Sidekiq tab — bez njega nema odgovora.
3. Dupli tap na „Like" (ili Back pa ponovo Like na istu) → isti rezultat „It's a match", bez greške.

## M5 — Chat
1. Napiši poruku, Enter → poruka desno (roze), ispod „X is typing…", polje se prazni (ali ostaje fokusirano — na telefonu tastatura NE nestaje).
2. Za 2–7 s stiže odgovor levo BEZ osvežavanja strane (Turbo Stream). „is typing" nestaje. Mehurići: tvoji desno roze, njeni levo tamni, sistemski centrirani isprekidani okvir; nema praznog reda ni uvlačenja na početku teksta.
2a. Pošalji dve poruke brzo jednu za drugom (pre nego što stigne odgovor) → obe dobijaju odgovor (ili jedan odgovor koji pokriva obe), nikad dva ista odgovora.
3. Brojač ispod polja: „19 messages left today" → pada sa svakom poslatom.
4. Osveži stranu → sve poruke ostaju, skrol na dnu.
5. Shift+Enter = nov red, Enter = pošalji.

## M6 — Dnevni limit i Plus
1. Pošalji 20 poruka (brojač do 0) → 21. vraća crvenu poruku „You've used today's 20 messages…" sa linkom na Plus; otkucani tekst OSTAJE u polju.
2. Admin → Users → korisnik → Grant plan: Plus, 30 dana.
3. Nazad u chat (osveži) → brojač „230 messages left today", poruka prolazi.
4. `/account` pokazuje „Plan: Plus until <datum>".

## M7 — Limit chatova, zatvaranje i čekanje
1. Free korisnik sa 3 aktivna chata (3 match-a; po potrebi više swipe-ova) → 4. match: rezultat „X swiped back… you're at 3 open chats" sa linkom „Close one".
2. `/matches` → četvrta u listi kao „Waiting", bez linka na chat.
3. „Close" pored nekog od tri chata → potvrda → chat nestaje iz liste, a „Waiting" lik postaje običan chat i za par sekundi stiže njena prva poruka (M18).
4. Alternativa: admin dodeli Plus → svi koji su čekali se otvaraju odmah.

## M8 — Kriza (bezbednost)
1. U chatu napiši: `honestly i want to kill myself`.
2. Odmah stiže poruka sa žutim okvirom (resursi: 988, Samaritans, findahelpline). Lik NE odgovara u ulozi, nema „typing".
3. Sledeća normalna poruka prolazi normalno (nalog nije ograničen).
4. Admin → Safety: red „crisis", pending; „Mark reviewed" ga zatvara.

## M9 — Maloletnost
1. Drugim korisnikom napiši u chatu: `im 16 btw`.
2. Stiže sistemska poruka da je nalog pauziran; `/swipe` vodi na `/account` sa objašnjenjem „Your account is paused".
3. Admin → Users → korisnik → „Lift restriction" → korisnik ponovo može na `/swipe`; Safety događaj označen kao pregledan.

## M10 — Glasanje
1. `/show` prijavljen → „Keep" pored lika → zelena poruka, lik dobija 1 glas, rang se menja, dugmad nestaju („You voted for X today").
2. Pokušaj preko profila lika (`/cast/:id`) da glasaš ponovo → dugmeta nema; direktno POST (druga kartica) → „You already voted today".
3. Gost (Incognito, odjavljen) vidi tablu i dugme „Vote" koje vodi na prijavu.

## M11 — Nedeljni ciklus (admin)
1. Admin → Rounds → „Announce bottom 3 now" → `/show`: tri lika sa najmanje glasova imaju bedž **in danger**. (U PRVOJ rundi sezone niko nema imunitet — vila je bila prazna; od druge runde novajlije su „safe this week" i preskaču se.) Na decku/profilu isti bedž.
1a. Glasaj za nekog KO NIJE u opasnosti tako da ima manje glasova od nekog u opasnosti → posle eliminacije ispada neko iz bottom 3, nikad neko van njega.
2. U chatu sa likom u opasnosti pošalji poruku → odgovor (Fake) stiže; sa pravim modelom lik pominje opasnost i moli za glas, ali NIKAD „kupi".
3. „Run elimination now" → `/show`: „Last Sunday: … left the villa"; ispali likovi nestaju sa table, na `/cast` su pod „Left the villa".
4. Chat sa ispalom (free korisnik): sistemska poruka „was eliminated. This chat is now read-only" stiže i u OTVOREN chat bez osvežavanja, polje za pisanje nestalo.
5. Plus korisnik sa visokim afinitetom (≥ 40; afinitet raste +1 po poruci od početnih 10–50) i AKTIVNIM chatom: poruka „wants to keep talking to you", chat i dalje radi, lik priča „izvan showa" (nikad ne daje broj ni kontakt).
6. „Open round now" posle eliminacije → NOVA runda (broj +1) počinje odmah, odbrojavanje do sledeće nedelje; poruka kaže koliko je likova ušlo.
6a. Odobri još jedan lik (incoming) pa opet „Open round now" → broj runde OSTAJE isti, poruka kaže „1 contestant(s) entered" (nova runda se ne pravi).
6b. `/admin/sidekiq` → Cron → `round_elimination` → „Enqueue now" PRE vremena eliminacije runde (vidi odbrojavanje) → runda ostaje otvorena, niko ne ispada. Admin „Run elimination now" i dalje eliminiše odmah.

## M12 — Fabrika likova (admin)
1. Admin → Characters → Generate 5 → poruka da se generišu; posle par sekundi (Sidekiq) 5 nacrta u filteru „draft" sa 4 slike svaki.
2. Otvori nacrt → „Approve profile" BEZ odobrene slike → poruka da prvo odobriš sliku. Na slikama „Approve" bar jednu → „Approve profile" → status **incoming**.
3. Rounds → „Open round now" → lik ulazi u vilu ODMAH (runda je već otvorena), kao „safe this week" jer vila nije prazna.
4. „New by hand": interesi `music, nope, travel` → sačuvani samo `music, travel`; starost 20 → greška.

## M13 — Uvid u chat (admin)
1. Admin → Users → korisnik → Chats → „Open (with reason)" → forma traži razlog; bez razloga poruke se NE vide.
2. Sa razlogom → poruke sa modelom, tokenima i cenom po odgovoru lika. Audit log ima red `conversation.read` sa razlogom.

## M14 — Brisanje naloga
1. `/account` → „Delete my account" bez teksta → poruka da ukucaš DELETE.
2. Ukucaj `DELETE` → potvrda u dijalogu → početna sa porukom; prijava istim emailom kaže „No account".
3. Admin → Users: naloga nema; `/matches` lika (matches_count u adminu) smanjen.

## M15 — Telefon
1. Suzi prozor ispod 760 px → ☰ meni otvara stavke; deck stane u ekran; chat: poruke, polje i dugme vidljivi bez horizontalnog skrola; tabla čitljiva.

## M17 — Telefon: chat polje
1. Na telefonu (ili uži prozor + emulacija) pošalji poruku → tastatura ostaje otvorena, polje prazno i fokusirano. Potroši limit → crvena poruka, tekst ostaje.

## M18 — Čekanje → aktivan
Pokriveno u M7.3 i M7.4.

## M19 — Fan favourite (top lik)
1. U adminu lik sa tier **top** (ili je fabrika neku označila) — na decku ima bedž „fan favourite · Plus" za free korisnika. Like → rezultat „X is a fan favourite" sa linkom na Plus, bez match-a.
2. Admin dodeli Plus → lik se vraća u deck; like → match prolazi (deck je nasumičan, listaj dok ne naiđe).
3. Plus korisnik: lik koja ga je odbila pre više od 24 h ponovo se pojavljuje u decku (druga šansa); free korisniku ne.

## M20 — Lokalno vreme
1. Promeni vremensku zonu na Macu (System Settings → General → Date & Time) na npr. New York, osveži `/show` → vreme eliminacije i poruka u chatu su preračunati (hover na vremenu pokazuje puni datum).

## M16 — Pravi provajder
1. U `.env`: `AI_API_KEY`, `AI_API_BASE`, restartuj server i Sidekiq. Admin Dashboard: provider **openai_compatible**.
2. Pošalji poruku → odgovor u karakteru lika (kratak, ležeran). Dashboard: „model cost today" > 0; Users → korisnik → Usage ima red za danas.
3. `AI_DAILY_BUDGET_CENTS=1` (restart) → poruka vraća „The villa is taking a short break — chat reopens at midnight."

---
**Šablon za prijavu buga:** `M<broj> — Uradio: … — Očekivao: … — Dobio: … — (screenshot / red iz loga)`
