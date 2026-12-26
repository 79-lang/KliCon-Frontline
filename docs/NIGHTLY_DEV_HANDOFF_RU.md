# KliCon Frontline — handoff v0.2 (26 Dec, 08:13 Yerevan)

This is a **reversible prototype branch**, not a merged release. The stable source remains `main`, commit `3c3f3070c18a5eaa74d9f78cb5b060793a07bc39`. Android baseline remains `ci/android-debug`. Review [the validated nightly code](https://github.com/79-lang/KliCon-Frontline/commit/ef4044a325ff798bf797f41ccbe180a329f5e86e) and [nightly CI](https://github.com/79-lang/KliCon-Frontline/actions/runs/51884584736).

## Current vertical slice

Base → Frontline → arrange squads (4×4) → automatic battle (4×8) → first-clear coins → confirmed Upgrades / Development → next wave, with saved placement, levels, wallet, HQ and cleared waves.

- Start: 10 coins, three infantry I squads, HQ I. First clear earns `10 + wave_number`; repeat/loss earns zero, free restoration. INF II costs 21; INF III 39; HQ II 49 increases capacity 3→4. Purchases are optional and atomic. All prices, exact wave compositions, enemy HP values, HQ and class limits are **prototype balance**, not the final economic design.
- 12 waves reachable with suggested path: buy infantry II after wave 1, III after wave 4, HQ II after wave 8; drag a fourth squad. End shows demo completion, not world conquest.
- Frontline: two-column rail shows only playable classes, no Reset, move/remove/add, cap and coin totals, occupied cells, error feedback and removal fade.
- Upgrades: six horizontal rows; infantry price button; confirmation; other classes are locked. Development holds HQ action. Bottom navigation badges indicate affordable offers and the next wave without acting automatically. Base art still contains original static embedded structures; no claim buildings progress visually.
- Art Direction: static UI/UX Detailed B 96×96 sample vs original 64×64, forest background, six figures in 174 px cell, 55.3/41.216 px frame widths, zoom comparison. Candidate is clearer in closeup, subtle at battle scale. **Owner approval still required before replacing real animation assets.**
- Last confirmed v0.2 guidance: max six visible figures per squad; actual strength up to 30 in future. Existing prototype only 1–3 real/visible infantry. Class caps and 10 vs 16 total are not finalized; HQ II can currently field four infantry because no other class is playable. Do not impose three-class cap yet and accidentally block the test campaign.

## Code map

| Area | Source |
|---|---|
| Scene/input/rendering, progress hints | `ui/main.gd` |
| Upgrades, HQ purchase dialog | `ui/upgrade_screen.gd`, `ui/development_screen.gd`, `ui/purchase_dialog.gd` |
| Formation/persistence | `combat/formation.gd`, `combat/progress.gd`, `combat/upgrades.gd` |
| Wave/economy/proposals | `data/rules.json`, `data/upgrades.json`, `data/headquarters.json` |
| Static art comparison | `ui/art_preview.gd`, `art/optional/preview/Blue_NE_96.png` |
| Existing battle simulation/visualization | `combat/simulation.gd`, `ui/battle_view.gd` |
| Android CI | `.github/workflows/android-debug.yml` |

## Verification

11 regression suites green: `check views base living army red_se hq progress_loop campaign deployment_save campaign_e2e`. Independent 960 seeded campaign trials; 14 real battles in complete E2E route (one loss, 12 first victories, one repeat), confirmed purchases, restart, 99 coins at end. 22 actual Godot graphical captures at 405×720 and 360×800. Signed APK (v2/v3), package/version/ARM64/minSdk 24 confirmed. Separate Android 15 x86_64 emulator smoke (same final game code) passed at 07:06: real touches through first victory and confirmed infantry II purchase, followed by force-stop and relaunch; move, remove, re-place, and another force-stop/relaunch preserved genuine edited deployment. Wallet, level, HQ and cleared wave were unchanged during drag/drop edits. [Twelve actual screenshots and genuine profile files](https://github.com/79-lang/KliCon-Frontline/actions/runs/51887461545/artifacts/17888721455). The complete smoke ran again at 08:13 with Android art preview and base/HQ captures in 9:16 and 20:9, preserving genuine saved profile files. [16 actual Android captures and logs](https://github.com/79-lang/KliCon-Frontline/actions/runs/51894332182/artifacts/17891336247). Physical ARM64 phone not tested; this emulator build is not the delivered APK. Do not confuse simulation samples with a guaranteed player win or render FPS.

## Next decisions and work (in order)

1. Owner tests on Android using [phone checklist](NIGHTLY_PHONE_TEST_RU.md). Fix actual usability/crash or scaling issues first.
2. Owner selects the art direction, then produce one small animation set at the approved size/direction. Preserve anchor and visual scale; verify frame timing, teammate readability and 3+3 formation in actual render.
3. Decide exact infantry progression (real 30 / visible max six), long-term HQ capacity, per-class caps, class unlocks and visual level development. Compare against current provisional research; do not treat old proposals as approved.
4. Only after that implement the next playable class and base visual progression, one vertical slice at a time.
5. World campaign, broader economy, day/night, audio, all classes, store release and production signing remain future milestones.

For future AI contributors: make one small reviewable change, use the repo as source of truth, run affected tests, confirm CI, and document evidence. No automatic merge to stable, new paid resources, secret signing material, or external publication without owner approval.
