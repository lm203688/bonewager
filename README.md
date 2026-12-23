# Bonewager: Crown of Dice

A turn-based, dice-crafting roguelite for iPhone and iPad. Godot 4.8, portrait 360×640 logical canvas, English only, premium offline (no ads, IAP, accounts, analytics or network).

## Run locally

```bash
# requires Godot 4.8
godot --headless --path . --import
godot --path .                       # desktop preview
xvfb-run -a godot --path . --resolution 720x1280 --script scripts/capture_shots.gd -- --capture
```

Logical controls: tap a die to HOLD, ROLL rerolls unlocked dice, select STRIKE / HOLD / WARD, PLAY HAND resolves, NEXT TURN advances. Pause opens How to Play / Abandon / Title.

## Project layout

```
project.godot, export_presets.cfg    Godot 4.8 iOS project-only preset (com.lixing.bonewager)
scenes/Bonewager.tscn                main Control
scripts/data.gd                      hands, stances, gamblers, relics, pacts, acts/enemies, copy
scripts/engine.gd                    deterministic rules engine + balance bot
scripts/save.gd                      local JSON progress, pacts, daily streak
scripts/audio.gd                     procedural SFX + three music loops
scripts/ui_kit.gd                    procedural canvas UI, dice, portraits, icons
scripts/main.gd                      screens, input, flow, battle presentation
scripts/capture_shots.gd             18 screenshots + 10 semantic pose checks
scripts/render_icon.gd               1024×1024 RGB icon
tests/                               test_rules.gd, test_state.gd, test_balance.gd, smoke_ui.gd
tools/                               balance_batch.gd, make_store_shots.py, check_copy.py, check_contrast.py, check_pages.py
shots/                               18 × 720×1280 captures
store/                               8 iPhone 6.9" + 8 iPad 13" frames
web/, index.html, privacy.html, support.html   static Pages site
docs/                                GDD.md, APP_STORE_METADATA_DRAFT.md, POSTMORTEM.md, contrast report
.github/workflows/ci.yml             boot, rules, state, balance, UI smoke, icon, captures, store, checks
```

## Verification

```bash
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64
$GODOT --headless --path . --script tests/test_rules.gd
$GODOT --headless --path . --script tests/test_state.gd
$GODOT --headless --path . --script tests/test_balance.gd
xvfb-run -a $GODOT --path . --resolution 360x640 --script tests/smoke_ui.gd
python3 tools/make_store_shots.py shots store
python3 tools/check_copy.py && python3 tools/check_contrast.py && python3 tools/check_pages.py
```

Latest local results: rules 98/98, state 31/31, UI smoke 186/186, balance 12/12 (80 seeds × 3 gamblers × fresh/full; 300-seed validation fresh 34.4% / full 67.3%), capture pose 10/10, copy PASS (grade 2.2), contrast PASS (min text 8.57:1, 18 simulations), Pages PASS (3 pages, icon, 16 store frames, 18 captures).

## Release state

- Local project complete and verified. Store metadata draft in `docs/APP_STORE_METADATA_DRAFT.md`; includes deliberate exclusions (no public TestFlight link, no Android/Web, no mainland China availability).
- App Store Connect app 6851014490: build 1 (VALID) submitted 2026-12-23, state WAITING_FOR_REVIEW. GitHub: https://github.com/lm203688/bonewager ; Pages: https://lm203688.github.io/bonewager/ ; archive workflow 51265237059 succeeded (Xcode 27 / iOS 27 SDK). See `docs/GDD.md` §8 and `docs/POSTMORTEM.md`.
- After approval, run `C:\Users\xing\Desktop\应用\游戏\工具\Sync-IosGameBackup.ps1` to create the local backup and update `备份清单.md` / `备份校验.json`.
