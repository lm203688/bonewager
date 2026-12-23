# Bonewager: Crown of Dice — Release Status

Updated: 2026-12-23 UTC

## App Store Connect
- **App name:** Bonewager: Crown of Dice
- **Apple ID:** 6851014490
- **Bundle ID:** com.lixing.bonewager (ASC bundle resource AJNJZ45Q67)
- **SKU:** bonewager-ios-001
- **Version:** 1.0
- **Version ID:** 3899495c-acd1-49e6-9c8c-91d12cb4fc08
- **Build:** 1 — ID 70218341-01ff-435c-907b-a47bfb757a78, processing VALID, attached to version
- **Submission ID:** 14c90c22-1712-4486-90b7-6551160b92e6
- **Status:** WAITING_FOR_REVIEW (submitted 2026-12-23T06:30:31Z)
- **Release mode:** Automatic after approval (ASC default)
- **App Store link (once live):** https://apps.apple.com/app/id6851014490

## Store configuration
- Price: USD 2.99 (manual schedule, USA base); no IAP, no ads, no subscriptions.
- Availability: 174 territories; China mainland off (`GET /v2/appAvailabilities/6851014490/territoryAvailabilities` → 175 total, 1 off = CHN).
- Categories: Games → Card (primary subcategory), Strategy (secondary).
- Age rating: 9+ (infrequent/mild horror/fear themes; infrequent/mild cartoon/fantasy violence).
- App privacy: Data Not Collected, published 2026-12-23.
- Metadata: English (US); description 1459 chars, keywords 76 chars, promo 166 chars, subtitle 23 chars; support and marketing URLs set.
- Screenshots: iPhone 6.9" ×8 and iPad 13" ×8, all COMPLETE and ordered 01–08.
- Review detail: contact + notes filled; no demo account required.
- App icon, build, export preset are in the GitHub repo `lm203688/bonewager`.

## Pages
- Landing: https://lm203688.github.io/bonewager/ (200)
- Privacy: https://lm203688.github.io/bonewager/privacy.html (200)
- Support: https://lm203688.github.io/bonewager/support.html (200)
- GitHub Actions CI run 51262589780: success.

## Build pipeline
- Archive workflow: `lm203688/followdeck-ios/.github/workflows/bonewager-ios-archive.yml`
- Successful run: 51265237059 — Xcode 27 / iOS 27 SDK, Godot 4.8 project-only export, signed IPA, altool upload succeeded.
- First run failed because the export preset lacked `application/export_project_only=true`; fixed in repo and re-run succeeded.

## Local verification (2026-12-23)
- Rules 98/98; State 31/31; Balance 12/12 (80 seeds × 3 gamblers × fresh/full: fresh 31.7%, full 60.4%, first boss 100%); 300-seed validation: fresh 34.4%, full 67.3%.
- UI smoke 186/186; capture pose 10/10, 18 screenshots 720×1280; store frames 8 iPhone + 8 iPad.
- Copy PASS (English-only, grade 2.2, keywords ok); Contrast PASS (8 pairs, min text 8.57:1, 18 simulations); Pages PASS.

## Next steps
1. Monitor App Store Connect read-only until review resolves. If rejected, read `appStoreReviewDetail` and review submission messages, fix and resubmit.
2. On READY_FOR_SALE: verify App Store page, run `C:\Users\xing\Desktop\应用\游戏\工具\Sync-IosGameBackup.ps1`, update `备份清单.md` and `备份校验.json`, update `docs/POSTMORTEM.md` Day 7/14/28 tables with real ASC data.
3. No TestFlight external link for this title.