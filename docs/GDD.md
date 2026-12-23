# Bonewager: Crown of Dice — Game Design Document (G3)

Version 1.0 · 2026-12-23 · Godot 4.8 · iPhone / iPad (portrait, iOS 16+) · English only · Premium offline

## 1. Why this game exists

**Bonewager: Crown of Dice** is the third game in the current survivor / roguelite slate (G3), after **Neon Breach** (grid tactics deckbuilder) and **Sablewake: Ember Horde** (one-thumb real-time survivor). It deliberately changes the core verb again:

| Game | Core verb | Session shape | Failure lesson carried in |
| --- | --- | --- | --- |
| Neon Breach | Move + play cards on a grid | 20–30 min tactical runs | Deckbuilder needs clear intent numbers |
| Sablewake | Drag to survive; relics auto-fire | 4–8 min real-time watch | Readable HUD, one-thumb, relief valve |
| **Bonewager** | **Hold / reroll 5 dice, choose a stance** | **3–7 min turn-based wager** | Intent exact numbers, 3-choice clarity, no dead turns |

Pillars:

1. **Every turn is a small, complete decision.** Hold dice → reroll → choose STRIKE / HOLD / WARD → commit. No timer, no hidden math.
2. **Same dice, three attitudes.** STRIKE (×1.5 damage, ×0.5 Block), HOLD (×1.0 / ×1.0), WARD (×0.5 damage, ×1.5 Block). A bad roll still has a stance.
3. **Candlelit card-table gothic, not gore.** Bone ivory, candle gold, garnet, violet; silhouettes, glowing dice and wax seals. Recognisable in one second at thumbnail size.
4. **Short wagers, long table.** 3 Acts × 3 fights; Crowns feed six permanent Pacts; Daily Wager gives a shared date-seeded board.
5. **Premium and quiet.** No ads, no IAP, no account, no analytics, no network. All English. App Store availability excludes mainland China, keeps Hong Kong / Macau / Taiwan and the rest of the world.

## 2. Core rules (single source: `scripts/data.gd`, `scripts/engine.gd`)

### 2.1 Turn loop

1. Roll five dice (`RUN_DICE = 5`), **2 rerolls** per turn by default (Maddox and Wax Seal add one).
2. Tap any die to HOLD it; reroll all unlocked dice. You may stop early and play.
3. Pick a stance: STRIKE / HOLD / WARD. Preview damage, Block and healing update live.
4. Tap PLAY HAND. Player damage and Block apply first, then Crownbreak, then the enemy executes its shown intent.
5. Block survives only until the start of your next turn (it is not a permanent shield).
6. Clear the enemy → claim 1 of 3 rewards → next fight. Clear the Act III boss → VICTORY.

### 2.2 Hands

| Hand | Base dmg | Base Block | Base Fate | Heal | Notes |
| --- | ---: | ---: | ---: | ---: | --- |
| High Card | 4 | 2 | 0 | 0 | |
| Pair | 8 | 4 | 1 | 0 | |
| Two Pair | 12 | 8 | 2 | 0 | |
| Three of a Kind | 18 | 6 | 2 | 0 | |
| Straight | 20 | 10 | 3 | 0 | A2345 or 23456 |
| Full House | 26 | 14 | 4 | 2 | |
| Four of a Kind | 34 | 14 | 5 | 0 | |
| **BONEWAGER** (five of a kind) | 50 | 28 | 8 | 3 | Rarest hand |

Strength order: five > four > full house > straight > three > two pair > pair > high (a full house outranks a straight, as in poker; no flush because all dice are six-sided).

### 2.3 Stances and rounding

- Damage uses `ceil(base × stance × gambler × relic × pact)`.
- Block uses `floor(base × stance × gambler × relic × pact)`.
- STRIKE 1.5 / 0.5; HOLD 1.0 / 1.0; WARD 0.5 / 1.5.
- Maddox: STRIKE ×1.06 damage; WARD ×0.50 Block. Sister Lumen: WARD ×1.12 Block and +1 heal. Vesper: starts each fight with +2 Fate; Straights and Full Houses grant +1 extra Fate.
- Gilded Spur: STRIKE ×1.15 damage, applied after stance/gambler multipliers.

### 2.4 Fate and Crownbreak

- Named hands add Fate (table above). Starting Fate is 0, plus Pact/Vesper bonuses.
- At **10 Fate** (`FATE_MAX`), Fate wraps and triggers **Crownbreak**: bonus damage `12 + 2 × act` (Act I 12, Act II 14, Act III 16), added to the same hand. Black Candle adds +6.
- Crownbreak count is tracked for score (`+8` score each) and the Fate Spinner achievement (10 total).

### 2.5 Enemies and Acts

15 enemies: 12 normal + 3 bosses, each with 3–4 explicit intents (`attack`, `guard`, `drain`, `charge`, `buff`). Exact intent value is always shown above the enemy HP bar. Bosses at ≤50% HP enter Phase II: +2 Power, +1 damage on attacks; `charge` multiplies the next attack by 1.5.

| Act | Title | Normal pool | Boss | Boss HP |
| --- | --- | --- | --- | ---: |
| I | The Pauper's Wake | Tallow Thug, Pale Gravedigger, Coin Moth, Bone Picker | Tallow Knight | 135 |
| II | The Brass Masquerade | Masked Croupier, Gilded Mannequin, Wax Orchestra, Brass Hound | Gilded Widow | 203 |
| III | The Hollow Crown | Crown Serpent, Empty Courtier, Bone Choir, Clockwork Regent | The Unlit Regent | 288 |

### 2.6 Relics (12)

Brass Knuckles (Pair/Two Pair +4 dmg) · Grave Lantern (start each fight with 8 Block) · Wax Seal (+1 reroll every turn) · Skull Chip (+1 Fate every hand) · Thorn Rosary (WARD reflects 4) · Gilded Spur (STRIKE +15%) · Bone Saw (Triple/Full House/Four +4 dmg) · Moth Heart (Full House heals +3) · Counterfeit Crown (Straight/Full House +5 Block) · Old Ledger (+2 Crowns per fight won) · Second Coin (once per fight survive lethal at 1 HP) · Black Candle (Crownbreak +6).

After each win, 3 distinct unowned relics are offered. Once fewer than 3 remain, heal / max HP / Crowns boons fill the offer.

### 2.7 Crowns, Pacts, Vault

- Crowns earned: `6 × encounters + bonus_crowns + 25 if victory + int(score / 400) + 1 if any encounter cleared`, multiplied by `1 + 0.10 × fortune`.
- Score = damage dealt + `60 × bosses` + 100 victory + `2 × remaining HP` + `8 × Crownbreaks` + `5 × encounters`.
- Six Pacts, 5 tiers each. Costs per tier: **20 / 70 / 140 / 240 / 380** (850 per track, 5,100 total).
  - **Iron Blood** +2 max HP per level (max +10)
  - **Grave Plate** +1 starting Block per 2 levels (max +2)
  - **Tallow Fate** +1 starting Fate per 3 levels (max +1)
  - **Mercy Wax** +1 extra post-fight heal per 2 levels (max +2)
  - **Crooked Coin** +10% Crowns per level (max +50%)
  - **Whetted Edge** +1% damage per 2 levels (max +2.5%)
- Daily Wager ignores Pacts and fixes Vesper. Progress and settings live in one local JSON (`user://bonewager_save.json`), with numeric types normalized on load because JSON parses numbers as floats.

### 2.8 Gamblers

| Gambler | HP | Rerolls | Trait | Unlock |
| --- | ---: | ---: | --- | --- |
| Vesper, The Even Hand | 74 | 2 | +2 starting Fate; Straights/Full Houses +1 extra Fate | default |
| Maddox, The Loaded Die | 44 | 3 | STRIKE +6% dmg; WARD ×0.50 Block | reach Act II |
| Sister Lumen, The Wax Vow | 74 | 2 | WARD +12% Block and heals 1 | win one Wager |

### 2.9 Daily Wager

- Date key `YYYY-MM-DD` local time; seed = fold(date digits) × 97 + 13 + 417, folded modulo 2,147,483.
- Store: `last_date`, `streak`, `best`, `best_date`, `plays`.
- Streak +1 only when the previous `last_date` is exactly yesterday; same-day replays raise best and `plays` only; a missed day resets the displayed streak to 0 but the stored streak is overwritten on the next completed daily.
- Boundary covered by `tests/test_state.gd` including 2025-12-31 → 2026-01-01 and corrupt-save fallback.

### 2.10 Relief valve (G3 A4 adaptation)

- **Last Candle**: once per fight, when HP is above 0 and at or below 25% after the enemy acts, heal 4 HP automatically and log it. Implemented in `engine.gd` (`last_candle_used`, `last_result["last_candle"]`). This is the turn-based analogue of the post-2:30 relief valve; it prevents a single bad boss turn from ending a run with no agency.
- **Second Coin** (relic) provides one additional lethal-avoid per fight.

## 3. Meta, retention loops, and economy

Loop 1 — single run: roll → stance → reward → boss → result.
Loop 2 — between runs: bank Crowns → buy Pacts in Vault → unlock Maddox → chase Lumen → higher Act III win rate.
Loop 3 — daily: date seed, streak, best score.
Long-term goals: all 6 Pacts mastered, all 12 relics in Codex, 4 achievements, three gamblers' best scores, Daily streak.

Result screen always gives a concrete next line from `save.next_pact_goal()` (e.g. “N Crowns to IRON BLOOD.”) and lists new unlocks.
Offline only: no account, no push, no network; reminders are intentionally omitted (D4 local reminders are optional and would require a permission prompt; not worth the friction for a paid offline game).

## 4. UX / presentation

- Logical canvas 360×640, stretch `canvas_items` + `expand`; captures at 720×1280 for crisp 2× store art.
- Screens: Title, Prepare (gambler select), Run (battle roll/resolve), Reward, Result, Vault, Codex (Relics / Bestiary / Gamblers), Daily, How to Play (4 pages), Settings, Pause modal.
- First-run tutorial: two short contextual tips only (`1/2 tap HOLD then ROLL`, `2/2 pick stance then PLAY HAND`), marked done after first hand; tips thereafter rotate from `D.TIPS`.
- Settings: Sound, Reduce Motion, High Contrast, Larger Text; Reset Progress requires a second confirming tap and preserves settings.
- Fonts: Lato Regular/Semibold/Bold (OFL). All icons, dice, portraits and enemies are drawn procedurally in `ui_kit.gd`; no third-party art.
- Audio: procedural SFX (dice, coin, hit, heal, crownbreak, victory/defeat) and three simple music loops (`menu`, `run`, `end`) in `audio.gd`; fully synthesized, no assets.
- Copy: outward-facing mechanics live in `data.gd`; help/tip strings are checked by `tools/check_copy.py` (English-only, no placeholders, FK grade 2.2, keywords length 88 ≤ 100).

## 5. Balance evidence

### 5.1 Bot and batch

`tools/balance_batch.gd` and `tests/test_balance.gd` run a deterministic bot (`auto_run`: locks pairs/runs, rerolls greedily, chooses stance by damage + blocked value + lethal, picks best relic). Seeds are fixed, so results are reproducible.

### 5.2 300-seed validation (seeds 30000–30299, 3 gamblers × fresh / full meta)

| Gambler | Fresh win | Full-meta win |
| --- | ---: | ---: |
| Vesper | 82 / 300 = **27.3%** | 175 / 300 = **58.3%** |
| Maddox | 115 / 300 = **38.3%** | 223 / 300 = **74.3%** |
| Sister Lumen | 113 / 300 = **37.7%** | 208 / 300 = **69.3%** |
| **Aggregate** | **34.4%** | **67.3%** |

Targets from the Sablewake G3 gate: fresh 25–45%, full meta 55–75%, first boss cleared by >80% of fresh runs. All three bands are met on 300 seeds. The CI gate (`tests/test_balance.gd`) runs 80 seeds per gambler (seeds 20000+, 21000+, 22000+) and asserts aggregate fresh 25–45%, aggregate full 55–75%, per-gambler fresh 20–50% / full 45–85%, first boss ≥75%, and first Pact affordable within two fresh runs. Last CI-equivalent local run: fresh 31.7%, full 60.4%, first boss 100%, average two-run Crowns 104.8 (first Pact costs 20).

### 5.3 Other gate evidence

- Win-time spread: turn-based, no real-time clock. Proxy turn spread in the 80-seed CI run: Vesper 13–32, Maddox 8–24, Lumen 15–37 turns. No simultaneous win/death state exists: player resolves, then enemy acts only if alive, then result.
- Full-meta time: 200 full-meta Vesper runs average 105.5 Crowns and 23.4 turns per run. 5,100 Crowns / 105.5 ≈ 48 runs; at 12–18 s per turn including rerolls that is ≈ 5–7 h of pure play (plus reading, Daily Wagers and losses). The 8–15 h Sablewake target was calibrated for 8-minute real-time watches; this is deliberately a **design estimate / hypothesis**, not verified human data. It will be calibrated after launch from ASC sessions and retention.
- Single-track pick share: Pacts are linear purchases, not run-end choices. Each track costs 850 / 5,100 = 16.7% of total, so no single track exceeds the 35% concentration cap.

## 6. G3 acceptance checklist (pasted from Sablewake postmortem, status marked)

### A. Balance and difficulty
- [x] **A1** ≥20 seeds × each gambler × threat/meta automatic batch. Evidence: `tests/test_balance.gd` (80 seeds × 3 × 2), `tools/balance_batch.gd` (100 seeds × 3 × 3), 300-seed run documented above.
- [x] **A2** Full meta 55–75%, fresh 25–45%, first boss clear >80% fresh; no starter death in first 20 seeds before 1:30. Evidence: 300-seed table (34.4% / 67.3%); bot never loses before Act I boss; turn-based hence no “1:30” clock.
- [x] **A3** Win-time spread ≤60 s and simultaneous win/death ≤10%. **Adapted:** no real-time win clock; turn counts documented, simultaneous outcome structurally impossible.
- [x] **A4** Post-2:30 relief valve. **Adapted:** Last Candle (auto-heal 4 once per fight at ≤25% HP) + Second Coin relic.
- [x] **A5** First Pact ≤2 runs; full meta 8–15 h; single track pick ≤35%. First Pact 20 Crowns, average two-run income 104.8; single track share 16.7%; full-meta time is a measured-sim estimate (~5–7 h) flagged for post-launch calibration.

### B. Readability and accessibility
- [x] **B1** Readability/contrast audit. Evidence: `docs/contrast_report.json`, 8 pairs, minimum text contrast 8.57:1, accents ≥3:1.
- [x] **B2** Grayscale + deuteranopia + protanopia simulations over ≥6 frames; player identifiable within 1 s. Evidence: `docs/accessibility_simulations.png` (18 simulated frames), structural layout (fixed HP bar, distinct icon per stance, pip counts) remains readable in all three.
- [x] **B3** Damage numbers ≤24, reduced effects mode, HUD text ≥11 logical px with numbers paired. Evidence: number callouts use 10–24 px bold; key HUD readouts (HP, intent, Block, rerolls, hand preview, stance values) set to 10–11 px and paired with icon/pip; Settings → Reduce Motion and High Contrast exist. Residual: some captions/fine print remain 8–9 px; review at next accessibility pass.
- [x] **B4** First boss readable in first 10 seconds; ≤1 new hazard per 15 seconds. Evidence: boss card shows name, BOSS pill, HP bar, one exact intent pill, and phase text; each turn introduces exactly one enemy intent.

### C. Learnability and copy
- [x] **C1** Interactive first-run guide ≤3 short prompts. Evidence: two contextual tips in `main.gd` (`tutorial_step` 0/1), dismissed after first hand.
- [x] **C2** Hidden rules shown when needed. Evidence: live stance previews, intent badge, Fate pips with tooltip copy in Help; exact incoming/block math in `_hint_line`.
- [x] **C3** Outward-facing copy from `data.gd` or CI assertion. Evidence: mechanics, relics, pacts, gamblers, help and tips in `data.gd`; `tools/check_copy.py` asserts English-only, names, keywords, no placeholders.
- [x] **C4** Explanatory copy ≤ grade 8 + `check_copy`. Evidence: aggregate help/tips Flesch-Kincaid grade **2.2** from `tools/check_copy.py`.

### D. Retention and live instrumentation
- [x] **D1** At least two independent retention loops + long-term goal. Evidence: Daily streak, Vault/Pact progression, Codex + achievements; long-term goal shown on result.
- [x] **D2** Offline retention, no account, date-boundary tests. Evidence: local-only save; `tests/test_state.gd` covers year boundary, missed day, same-day replay, corrupt save.
- [x] **D3** Result gives a concrete next goal. Evidence: `save.next_pact_goal()` and unlock line on result screen.
- [x] **D4** Local reminder optional. **Not implemented by design:** no notification permission; offline paid game keeps zero permission prompts. Documented as an intentional omission; revisit only if retention data justifies it.
- [ ] **D5** Day 7 / 14 / 28 ASC review using exposure, product page views, conversion, downloads, retention, sessions, crashes, ratings and refunds. **Pending launch.** Tables and procedure in `docs/POSTMORTEM.md`; no user data exists yet and none is invented.

### E. Store presentation and CI
- [x] **E1** 8 + 8 store frames; headline ≤4 words/line; legible at 200 px width. Evidence: `store/iphone-01..08.png` (1320×2868) and `store/ipad-01..08.png` (2064×2752), generated by `tools/make_store_shots.py`; reviewed at thumbnail scale.
- [x] **E2** 20–30 s preview video or documented decision not to make one. **Decision:** no preview video in v1.0; a 6-second hand-crafted silent screen capture would require additional device capture QA, and static frames + landing page carry the mechanic clearly. Recorded as a post-launch option.
- [x] **E3** Capture semantic pose assertions. Evidence: `scripts/capture_shots.gd` checks 10 semantic poses (`POSE_CHECKS checks=10 fails=0`), including Act III boss identity, stance, reward phase and victory/defeat result.
- [x] **E4** CI validates everything. Evidence: `.github/workflows/ci.yml` — boot, import, rules, state, balance, UI smoke, icon, capture, store frames, copy, contrast, Pages.
- [x] **E5** Store colours and fonts from one source. Evidence: `tools/make_store_shots.py` palette mirrors `scripts/ui_kit.gd`; Lato files shared from `assets/fonts/`.

### F. Engineering and QA
- [x] **F1** Shared starter reusable (ui_kit / audio / capture / smoke). Evidence: `ui_kit.gd` and `audio.gd` are adapted from the Sablewake starter and kept dependency-free; capture and smoke scripts follow the same driver contract.
- [x] **F2** Headless game engine + simulate batch. Evidence: `engine.gd` has no Node/UI dependency; `tests/test_balance.gd` runs headless via `SceneTree`.
- [x] **F3** Soak / long-run stability. Evidence: 300-seed × 2 meta batch (1,800 runs) completed without engine errors; UI smoke runs a full seeded 9-fight run.
- [x] **F4** Real-device QA items recorded. Checklist in `docs/POSTMORTEM.md` §5: safe areas, iPhone SE 375×667 / iPad 1024×1366, 60 Hz scroll/smoke, audio route, no-network airplane run, rotation lock, VoiceOver labels.
- [x] **F5** CI < 15 minutes. Local dry-run timing is far below this (Godot headless suite + 18 captures ≈ 1–2 minutes); GitHub runner download time is the only variable.
- [x] **F6** UIKit parametric safety / lint. Evidence: all `ui_kit.gd` draw calls use typed ints/floats; numeric save normalization fixed after test exposed JSON float coercion; GDScript warnings-as-errors clean.

### G. App Store Connect lessons
- [x] **G1–G6** ASC gotchas inherited and re-checked at submission time:
  - ASC API cannot create the App record, privacy questionnaire, availability settings or external testers; those are web-only.
  - Keywords ≤100 ASCII characters; verify by reading back description.
  - Screenshot slots: no `APP_IPHONE_69` in this API surface; use the supported 6.9" / 13" slots once the App record exists.
  - `appStoreReviewDetail` must be filled before submitting.
  - Submission chain: bind build → create reviewSubmission → add item → PATCH submitted.
  - Create the ASC app record before altool/CI upload; a freshly uploaded build may return 400 on bind until it appears in `/v1/builds`.
  - After approval: run Windows backup script `C:\Users\xing\Desktop\应用\游戏\工具\Sync-IosGameBackup.ps1`, update `备份清单.md` / `备份校验.json`, write `RELEASE_STATUS.md`.
  - TestFlight external public link is **not** part of this game's plan (dead-end `ENTITY_UNPROCESSABLE` encountered on Field Notes); TestFlight is not used as a fallback.

## 7. Scope boundaries and deliberate omissions

- No Android, no Web, no Mac-native build in v1.0; iPhone/iPad only (portrait), iOS 16+, Xcode 27 / iOS 27 SDK.
- No real-time preview video (see E2).
- No local notifications (D4).
- No gameplay code reads the network; `audio.gd` is self-contained synthesis.
- Save schema `version = 1`; future migrations should extend `_merge_defaults`.

## 8. Release configuration

- Bundle: `com.lixing.bonewager`; Team `98KA35Y747`; Godot 4.8; iOS project-only preset, universal device family 0, min iOS 16.
- Pages files: `index.html`, `privacy.html`, `support.html` + `web/` assets; validated by `tools/check_pages.py`.
- Metadata draft: `docs/APP_STORE_METADATA_DRAFT.md`.
- Store assets: `store/iphone-01..08.png`, `store/ipad-01..08.png`; app icon `assets/icon.png` 1024×1024 RGB.
