# TEST PLAN — vila

Dve vrste: **automatski** (RSpec, `bundle exec rspec`) i **ručni** (QA-VODIC.md, pre svakog commita većeg feature-a).
Status: ✅ prošao (A1–A49 zeleni 22.12.2026, 101 primer) · 🔄 napisan, čeka `rspec` na Macu · ⬜ budući.

## Automatski (RSpec)

| # | Test | Fajl | Status |
|---|------|------|--------|
| A1 | Registracija: bez 18+ checkbox-a nalog NE nastaje; verzija Uslova se beleži; nov nalog ide na kviz | `spec/requests/auth_spec.rb` | ✅ |
| A2 | Prijava: pogrešna lozinka / nepostojeći / banovan; ban važi odmah i za otvorenu sesiju; reset lozinke | isto | ✅ |
| A3 | Onboarding: bez kviza nema igre; oznake iz odgovora; Google nalog potvrđuje 18+ na kvizu | `spec/requests/onboarding_spec.rb` | ✅ |
| A4 | Deck pokazuje samo odobrene likove u vili (nacrt/eliminisana ne), AI bedž na kartici | `spec/requests/swipes_spec.rb` | ✅ |
| A5 | Like + match → Match, Conversation (token 24), prva poruka lika (opener) sa tokenima | isto | ✅ |
| A6 | Garancija: posle 3 odbijanja sledeći like sigurno prolazi | isto | ✅ |
| A7 | Limit aktivnih chatova (free 3): četvrti match čeka (`waiting`), bez opener-a | isto | ✅ |
| A8 | Poruka: upis, job sa kašnjenjem 2–7 s, odgovor sa tokenima/cenom, `usage_days`, afinitet | `spec/requests/chat_spec.rb` | ✅ |
| A9 | Chat: treće lice 404, brojčani ID 404 | isto | ✅ |
| A10 | Dnevni limit plana (free 20 / Plus 250) zaustavlja poruke; turbo odgovor 422 sa porukom | isto | ✅ |
| A11 | Read-only chat posle eliminacije; job preskače zatvoren chat i ne odgovara dvaput | isto | ✅ |
| A12 | **TROŠAK: globalni dnevni plafon zaustavlja chat, ne sajt; 0 = bez plafona; cena po modelu; Fake u testu** | `spec/requests/cost_guard_spec.rb` | ✅ |
| A13 | Kriza: resursi van uloge, bez poziva modelu, SafetyEvent; nalog NIJE ograničen | `spec/requests/safety_spec.rb` | ✅ |
| A14 | Maloletnost: nalog ograničen (chat/swipe staju), SafetyEvent, admin vraća; šabloni uski; pravila u promptu | isto | ✅ |
| A15 | Glasanje: 1 dnevno, drugi odbijen, sutra ponovo; tabla (rang, opasnost, odbrojavanje); bez runde ne; kviz obavezan | `spec/requests/show_votes_spec.rb` | ✅ |
| A16 | Scheduler: runda = kalendarska nedelja (pon 00:00 / čet 12:00 / ned 20:00, Belgrade), idempotentno | `spec/services/rounds_spec.rb` | ✅ |
| A17 | Open: incoming → active sa imunitetom, neodobreni ne, stara runda zatvorena bez eliminacije | isto | ✅ |
| A18 | Danger: bottom 3 po glasovima, imune preskače, idempotentno | isto | ✅ |
| A19 | Eliminate: najslabije ispadaju, RoundResult, chatovi read_only / alumni (Plus + afinitet ≥ 40), alumni chat radi | isto | ✅ |
| A20 | Admin kapija: gost/običan korisnik ne; Sidekiq UI 404; liste se renderuju | `spec/requests/admin_spec.rb` | ✅ |
| A21 | Lik: odobrenje profila (draft → incoming) i slika, generisanje u pozadini, ručno pravljenje (interesi iz rečnika, AGE_MIN) | isto | ✅ |
| A22 | Korisnik: ručna dodela plana + audit, restrikcija, ban/unban, pretraga; runde ručno; sezone | isto | ✅ |
| A23 | Brisanje naloga briše chatove, swipe-ove, glasove, pretplate | `spec/requests/privacy_spec.rb` | ✅ |
| A24 | Admin otvara tuđ chat SAMO sa razlogom (audit `conversation.read`) | isto | ✅ |
| A25 | AI bedž na profilu, decku i u chatu; nacrt/povučen 404; Sentry maskira email; filter parametara | isto | ✅ |
| A26 | Fake provajder: determinističan, broji tokene, zadati odgovori | `spec/services/ai_provider_spec.rb` | ✅ |
| A27 | OpenAI-kompatibilan adapter: parsira odgovor i usage, ProviderError na grešku; bez stuba pada (webmock) | isto | ✅ |
| A28 | Fabrika: N nacrta, 4 slike, jedinstvena imena, 21+, interesi iz rečnika, reproduktivno po seed-u | `spec/services/characters_factory_spec.rb` | ✅ |
| A29 | Cron raspored: klase postoje, redovi postoje, cron validan, jobovi bezbedni bez sezone | `spec/jobs/sidekiq_schedule_spec.rb` | ✅ |
| A30 | Rack::Attack: prijava 10/10 min, registracija 5/h po IP (429 + Retry-After) | `spec/requests/rate_limit_spec.rb` | ✅ |
| A31 | Pamćenje: sažetak na 20 poruka od poslednjeg, samo Plus, ulazi u prompt, košta i beleži se | `spec/services/memory_spec.rb` | ✅ |
| A32 | Retencija: stari swipe-ovi, poruke zatvorenih chatova, pregledani događaji, stari audit | `spec/services/retention_spec.rb` | ✅ |
| A33 | Javne strane: početna, kako radi, Plus, AI, Uslovi/Privatnost sa verzijom, cast, /up; bez „dating"; slike kroz ActiveStorage | `spec/requests/pages_spec.rb` | ✅ |
| A34 | Modeli: User (normalizacija, otisak sesije), Plan, Subscription, Conversation, Match, Vote, Character (odobrenje traži sliku), Analytics::Track | `spec/models/models_spec.rb` | ✅ |
| A35 | Obaveštenje „nije čovek" na početku chata i ponovo posle 3 h razgovora | `spec/requests/chat_spec.rb` | ✅ |
| A36 | Trka u odgovoru: poruka poslata usred generisanja dobija svoj odgovor (`replies_to_id`), ponovljen job ne pravi dupli | isto | ✅ |
| A37 | Prva runda sezone: prazna vila = bez imuniteta, pa ima opasnosti i eliminacije; vila se nikad ne prazni (bar jedna ostaje) | `spec/services/rounds_spec.rb` | ✅ |
| A38 | Admin „Open round now": nova runda posle zatvorene (sledeći čet/ned), novajlije ulaze u otvorenu odmah; drugi klik ne pravi novu rundu | isto | ✅ |
| A39 | Eliminacija SAMO iz objavljenog bottom 3; waiting match ne postaje alumni | isto | ✅ |
| A40 | Waiting match postaje aktivan kad se zatvori chat ili stigne Plus; prva poruka tada; lik koja je ispala → read_only | `spec/requests/matches_spec.rb` | ✅ |
| A41 | Fan favourite (top) samo sa Plus-om; posle Plus-a vraća se u deck; druga šansa posle 24 h samo za Plus | isto | ✅ |
| A42 | Dupli like (dupli tap, Back pa klik) vraća isti rezultat bez 500 | isto | ✅ |
| A43 | Modelu ide SAMO nadimak, nikad deo emaila (prompt i sažetak); prompt zabranjuje razmenu kontakta | `spec/requests/safety_spec.rb` | ✅ |
| A44 | Safety: pametni apostrof (’), kms/unalive, 16yo/sixteen; lažno pozitivni (15 minutes away, 12 hours into, sister is 16) NE pauziraju | isto | ✅ |
| A45 | Budžet: prazan ENV = podrazumevano; plafon važi i za opener i sažetak; cena po traženom modelu kad provajder vrati drugo ime | `spec/requests/cost_guard_spec.rb` | ✅ |
| A46 | Prijava ne otkriva da li adresa ima nalog; `return_to=mailto:a@b@c` ne puca | `spec/requests/auth_spec.rb` | ✅ |
| A47 | Raspored: YAML ispravan, cron sa zonom Europe/Belgrade | `spec/jobs/sidekiq_schedule_spec.rb` | ✅ |
| A48 | Fabrika pravi PNG (ne SVG) — slike se prikazuju kroz ActiveStorage | `spec/services/characters_factory_spec.rb` | ✅ |
| A49 | Ručno otvorena runda živi po svom rasporedu: cron u ponedeljak je ne zatvara (bez duplikata, imunitet ostaje) nego uvodi nove novajlije, cron opasnost/eliminacija čekaju njen četvrtak/nedelju | `spec/services/rounds_spec.rb` | ✅ |

## Ručni (QA-VODIC.md)

| # | Test | Status |
|---|------|--------|
| M1 | Seed + prvo pokretanje: 12 likova u vili, runda otvorena, admin ulazi | ⬜ |
| M2 | Registracija bez checkbox-a pada; sa checkbox-om vodi na kviz; kviz → deck | ⬜ |
| M3 | Deck: slike se listaju tapom, ← → sa tastature, pass/like, rezultat na vrhu | ⬜ |
| M4 | Match: „It's a match" → chat; prva poruka lika stiže sama (Sidekiq radi) | ⬜ |
| M5 | Chat: poruka ode, „kuca…", odgovor stigne bez osvežavanja (Turbo Stream), brojač poruka pada | ⬜ |
| M6 | Chat limit: posle 20 poruka 422 poruka sa linkom na Plus; admin dodeli Plus → radi dalje | ⬜ |
| M7 | Četvrti match bez Plus-a = „waiting" u listi chatova | ⬜ |
| M8 | Kriza u chatu: odgovor sa resursima, bez odgovora lika, događaj u Admin → Safety | ⬜ |
| M9 | „im 16" u chatu: nalog pauziran, /account objašnjava, admin „Lift restriction" vraća | ⬜ |
| M10 | Tabla: glas, drugi glas odbijen, rang se menja, odbrojavanje teče | ⬜ |
| M11 | Admin Rounds: bottom 3 → bedž „in danger" na tabli i kartici; eliminacija → chat read-only, alumni za Plus; drugi „Open round now" ne pravi novu rundu; cron „Enqueue now" pre vremena ne eliminiše | ⬜ |
| M12 | Admin Characters: Generate 5 → nacrti sa slikama; approve profil + slike; sledeći „Open round" ih uvodi | ⬜ |
| M13 | Admin: otvaranje tuđeg chata traži razlog; audit ima red | ⬜ |
| M14 | Brisanje naloga: DELETE potvrda; posle toga prijava nemoguća, chatovi nestali | ⬜ |
| M15 | Telefon (< 760 px): meni ☰, deck i chat upotrebljivi, nema horizontalnog skrola | ⬜ |
| M16 | Pravi provajder (AI_API_KEY): odgovor stiže, admin Dashboard pokazuje trošak > 0 | ⬜ |
| M17 | Chat na telefonu: posle slanja tastatura ostaje otvorena, polje se prazni; pri grešci (limit) tekst ostaje | ⬜ |
| M18 | Zatvaranje chata („Close") oslobađa mesto — waiting match se otvara sam i stiže njegova prva poruka | ⬜ |
| M19 | Fan favourite bez Plus-a: „is a fan favourite" rezultat; posle Plus-a ponovo u decku i match prolazi | ⬜ |
| M20 | Vremena (tabla, poruke) se prikazuju u lokalnoj zoni pregledača (promeni zonu na Macu i osveži) | ⬜ |
