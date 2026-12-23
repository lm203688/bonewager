# Bonewager: Crown of Dice — App Store Metadata Draft

Status: ready for ASC entry; App Store record not yet created (Windows environment required for ASC/GitHub credentials).

## Identity
- **Name (30):** Bonewager: Crown of Dice (25 chars)
- **Subtitle (30):** Roll bones. Break fate. (23 chars)
- **Bundle ID:** `com.lixing.bonewager`
- **SKU:** `bonewager-ios-001`
- **Primary language:** English (U.S.)
- **Team ID:** `98KA35Y747`
- **Version:** 1.0 (build 1)
- **Copyright:** © 2026 Lixing. All rights reserved.

## Pricing & Availability
- **Price:** USD 2.99 (paid app, no in-app purchases, no subscriptions, no ads)
- **Availability:** All territories **except China mainland (CHN)**. Keep Hong Kong, Macau, Taiwan and all other regions. Verify via `GET /v2/appAvailabilities/{app}/territoryAvailabilities?limit=200` after web setup.
- **Distribution:** iPhone and iPad, portrait only, iOS 16.0+.

## Categories
- Primary: Games → Card (or Dice if the ASC slot is available; verify allowed subcategory on the live App record).
- Secondary: Games → Strategy (Roguelike is not an App Store subcategory).

## Promotional Text (170)
Five dice. Two rerolls. Three stances. Hold what talks, reroll the rest, and choose STRIKE, HOLD or WARD before the crown answers. A premium offline dice-crafting roguelite.

## Description
Five dice, two rerolls and a table full of bad intentions.

Bonewager: Crown of Dice is a turn-based dice-crafting roguelite. Every turn you hold the dice worth keeping, reroll the rest, then decide how to play the hand: STRIKE for blood, HOLD for balance, or WARD for the long night. The dice decide what you can do. The stance decides what it costs.

THREE ACTS. THREE CROWNED BOSSES.
Climb The Pauper's Wake, The Brass Masquerade and The Hollow Crown. Twelve normal enemies and three bosses show their exact next move above the health bar. Break each boss at half health and they change their tune.

TWELVE RELICS. SIX PERMANENT PACTS.
Claim one of three relics after every fight. Turn humble pairs into chip damage, make STRIKE hit like a verdict, or refuse one death per fight. Spend the Crowns every wager earns on six permanent Pacts with five tiers each in The Vault.

THREE GAMBLERS.
Vesper reads the table. Maddox brings three rerolls and a short fuse. Sister Lumen turns WARD into a warm shield. Each one changes how you hold, reroll and commit.

DAILY WAGER.
The same date-seeded board for every player, every day. Vesper only, no Pacts, no advantage. Keep a streak alive and chase the daily best.

PREMIUM. OFFLINE. QUIET.
No ads. No in-app purchases. No account. No analytics. No tracking. Everything saves locally on your device. Play with one thumb, without a timer, for five minutes or five hours.

Roll the bones. Break fate. Crown yourself.

## Keywords (100 max, ASCII)
`dice roguelike,poker roguelite,offline rpg,turn based dungeon,crown,skeleton` — 87 characters. Read back after writing.

## URLs
- Support URL: `https://lm203688.github.io/bonewager/support.html`
- Privacy Policy URL: `https://lm203688.github.io/bonewager/privacy.html`
- Marketing URL: `https://lm203688.github.io/bonewager/`
- Support email: `lm203688@gmail.com`

## App Privacy Answers
- **Data Not Collected** (no tracking, no third-party SDKs, no account, no IAP).
- Privacy Policy URL as above; must be published and returning HTTP 200 before submission.

## Age Rating
- Expected **12+** (infrequent/mild fantasy violence; infrequent/mild horror themes; simulate gambling = none — no wagering with real money). Final answers to mirror Apple's questionnaire at setup.

## Review Notes
Bonewager: Crown of Dice is a single-player offline game. No login, purchase or network access is required to reach every screen. From the title screen the reviewer can use BEGIN WAGER (standard run), DAILY WAGER, THE VAULT, CODEX, HOW TO PLAY and SETTINGS immediately. A standard run is three Acts of three fights; the first fight is short and the intent above the enemy shows the exact incoming damage. No TestFlight external link is used for this title.

## Screenshots
- iPhone 6.9" (1320×2868): `store/iphone-01.png` … `store/iphone-08.png`
- iPad 13" (2064×2752): `store/ipad-01.png` … `store/ipad-08.png`
- Order / headlines:
  1. BET YOUR BONES. — title / a dice-crafting roguelite
  2. BREAK THE UNLIT REGENT. — Act III boss
  3. CRAFT THE PERFECT HAND. — Act I roll & hold
  4. ONE HAND. THREE ATTITUDES. — resolve panel
  5. BUILD A BROKEN TABLE. — relic reward
  6. CHOOSE YOUR CONFIDENCE. — gambler select
  7. EVERY FALL FEEDS THE NEXT. — The Vault
  8. CLAIM THE HOLLOW CROWN. — victory result

## Build & CI
- Godot 4.8 project-only iOS export, Xcode 27 / iOS 27 SDK archive via GitHub Actions on macOS runner.
- Upload with ASC API key (`J39AX4B592`, issuer `06f76b21-eb9c-462e-982e-2632007dacc5`; secrets stay in the private release repo and are never logged). Create ASC app record before first altool upload.
- After approval: run `C:\Users\xing\Desktop\应用\游戏\工具\Sync-IosGameBackup.ps1`, update `备份清单.md` and `备份校验.json`, write `RELEASE_STATUS.md`.
