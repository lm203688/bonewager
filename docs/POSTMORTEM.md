# Bonewager: Crown of Dice — Pre-Launch Retrospective and G3 Calibration Ledger

Date opened: 2026-12-23 (G3 in the survivor/roguelite slate; after Neon Breach and Sablewake: Ember Horde).
Status: v1.0 submitted to App Review on 2026-12-23 (ASC App ID 6851014490, build 1, submission 14c90c22-1712-4486-90b7-6551160b92e6, state WAITING_FOR_REVIEW). No user data yet; Day 7/14/28 tables below remain empty until real ASC data is available.

This document follows the Sablewake postmortem handoff: a development-close retrospective is written now, then updated with **real App Store Connect data only** at Day 7 / 14 / 28. Nothing below labelled “hypothesis” may be promoted to “verified” until there is evidence.

## 1. Verified facts ledger (from this build, not from users)

| Item | Verified value | Source |
| --- | --- | --- |
| Rules tests | 98 checks, 0 fails | `tests/test_rules.gd` |
| Save/state tests | 31 checks, 0 fails | `tests/test_state.gd` |
| UI smoke | 186 checks, 0 fails | `tests/smoke_ui.gd` under xvfb 360×640 |
| Balance gate (80 seeds × 3 × 2) | fresh 31.7%, full 60.4%, first boss 100% | `tests/test_balance.gd` |
| 300-seed validation | fresh 34.4%, full 67.3% | seeds 30000–30299, Vesper/Maddox/Lumen |
| Capture pose checks | 10 checks, 0 fails, 18 frames at 720×1280 | `scripts/capture_shots.gd` |
| Copy check | English-only, Grade 2.2, 0 placeholders, keywords 87 chars | `tools/check_copy.py` |
| Contrast | 8 pairs, minimum text contrast 8.57:1, 18 colour-vision simulations | `docs/contrast_report.json` |
| Store frames | 8 iPhone 1320×2868 + 8 iPad 2064×2752 | `store/` via `tools/make_store_shots.py` |
| App icon | 1024×1024 RGB | `assets/icon.png` via `scripts/render_icon.gd` |
| Pages | 3 pages, 8 gallery images; validator PASS | `tools/check_pages.py` |
| Real user data | none yet; build 1 uploaded, attached and submitted 2026-12-23 (WAITING_FOR_REVIEW) | ASC API readback |

## 2. What worked (development close)

1. **Changing the core verb again** kept the slate fresh: deckbuilder → real-time survivor → dice-crafting. The shared turn contract (roll → hold → stance → commit) is explainable in two tutorial cards and one result line.
2. **Single-source data + deterministic engine** made the 300-seed balance sweep possible headless. The automatic bot exposed real problems before release: Maddox at 100% fresh win and Vesper at 10% on one seed range.
3. **The save-normalization bug was caught by the state test**: JSON loads every number as float, so the original `typeof` merge reset all numeric progress to defaults. `_merge_defaults` now coerces numeric leaves; round-trip, corrupt-save and year-boundary tests lock it down.
4. **Visual capture caught layout defects** that unit tests cannot: the `ColorRect` background was painting over the root `_draw`; the 10–11 px HUD bump collided with the hint/relic labels; the codex colour call passed a string as alpha. Capture + semantic pose assertions now guard these.
5. **Premium offline scope stayed clean**: no network code, no ads/IAP/account, all assets procedural or OFL Lato; export excludes tests/tools/shots/store/web/docs.

## 3. What did not work / risks

1. **Short sessions vs full-meta time.** Simulated full-meta play is ~48 runs at ~105 Crowns/run and ~23 turns/run (≈5–7 h at human turn pace), below the 8–15 h Sablewake target, which was calibrated for 8-minute real-time watches. Raising Pact costs further risks feeling grindy without real retention data. Keep as hypothesis; check Day 7/14/28 sessions and Vault purchase progression before changing.
2. **Tiny captions.** Core HUD values were raised to 10–11 px, but some captions remain 8–9 px (relic counts, sublabels). Revisit if testers report strain on iPhone SE.
3. **Seed sensitivity of the bot.** Vesper fresh win rate varied from 10% to 26% across 80-seed windows before the HP buff; 300 seeds gave the stable 27.3%. CI uses 80 seeds and aggregate gates, so a single bad window could flake; widen CI to 120 seeds if it proves flaky.
4. **No preview video.** Decided against a 20–30 s video for v1.0; static frames and the landing page carry the mechanic. Revisit only if product page conversion underperforms.
5. **No local reminders.** Keeps zero permission prompts; Daily Wager streak may lose without a nudge. Validate streak return rate first.
6. **Maddox' 3-reroll identity is hard to balance** across meta tiers; he remains the highest full-meta win rate (74.3%). If live data shows he dominates non-meta play, adjust STRIKE from +6% to +4% instead of removing the reroll.

## 4. Post-launch calibration plan (D5) — fill with real ASC data only

Collect from App Store Connect / Sales & Trends / Analytics (no guessing, no estimating, record “no data” if unavailable):

- Impressions, product page views, conversion rate, first-time downloads, redownloads.
- Crash-free sessions / crashes, sessions per device, average session length, retention Day 1/7/14/28 (if available).
- Ratings / reviews themes, refunds (if available), support emails.
- In-game design questions answered by the above: which gambler is played, Act III clear rate proxy (reviews can't give it; add no telemetry because the privacy promise is Data Not Collected — use qualitative feedback only).

| Checkpoint | Exposure | Product page views | Conversion | Downloads | Sessions/device | Crash-free | Day 7 retention | Ratings (avg/count) | Refunds | Decision |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | --- |
| Day 7 | — | — | — | — | — | — | — | — | — | pending launch |
| Day 14 | — | — | — | — | — | — | — | — | — | pending launch |
| Day 28 | — | — | — | — | — | — | — | — | — | pending launch |

Decision rules to apply at each checkpoint:

- If product page conversion is weak while impressions are healthy → store frame/thumbnail or subtitle test (do not change rules).
- If downloads are healthy but Day 7 retention is weak → examine Vault pacing, Daily streak, and whether the first 3 fights are too easy/hard; adjust one variable, rerun `tests/test_balance.gd`.
- If refunds/reviews cite length or difficulty → revisit full-meta time estimate and “Last Candle” relief strength.
- Any change is recorded with a before/after hypothesis and verified against a fresh batch and, where applicable, updated ASC data.

## 5. Real-device QA checklist (to run on Windows/Xcode device or TestFlight internal only)

- [ ] iPhone SE (375×667) and iPhone 17 Pro Max safe areas: title, battle, reward, result, pause, Vault, Codex, Daily, Help, Settings.
- [ ] iPad 13" (2064×2752) layout: stage centred, no stretched background, text not clipped.
- [ ] Portrait lock; rotation ignored.
- [ ] Airplane mode full 9-fight run; no network prompt.
- [ ] Audio: music/SFX toggle, route change (speaker/headphones), silent switch behaviour.
- [ ] Reduce Motion and High Contrast visibly change effects/outline; Larger Text affects help/codex.
- [ ] Reset progress double-tap on device; relaunch confirms persistence.
- [ ] Daily streak across local midnight (manual clock change) behaves as in `test_state.gd`.
- [ ] No crash across 20 consecutive runs; memory stable.
- [ ] Xcode 27 / iOS 27 SDK archive succeeds from CI; build number increments cleanly.

## 6. Carry-forward gates for G4 (next game)

Sablewake → Bonewager already carried A1–G6; Bonewager's handoff to G4 adds:

1. **H1** Keep a single-source data table and deterministic bot from M1, not as a cleanup task.
2. **H2** Add a save round-trip test on day one whenever JSON persistence is added (float coercion is the default trap).
3. **H3** Capture must fail the build on semantic pose mismatch and on flat/black frames (this build's background-overdraw bug).
4. **H4** Accessibility check must run in CI on every capture change; include the 200 px thumbnail review.
5. **H5** Post-launch review and Day 7/14/28 table are mandatory before declaring a game done; until then label every unmeasured number as hypothesis.
6. **H6** Do not build a public TestFlight link pipeline for a premium single-player title; rely on internal builds and App Review.
