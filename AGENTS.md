# KliCon Frontline — development instructions

## Goal and source of truth

KliCon Frontline is an original, portrait-first Android strategy game built with Godot 4.8 and GDScript. The player deploys squads on a 5×4 grid, watches automatic battles on a combined 5×8 field, wins rewards and improves the army. Longer-term goals include a living base and world conquest; these are outside the first mobile vertical slice.

**Current lineage: `dev/v0.7`.** Start subsequent feature work from its latest verified head after checking for product changes; the last verified gameplay commit is `f7be0a1d8c2786417863796478784d7cdf0b6e99`. Read [current handoff](docs/V07_DEV_RU.md), [owner decisions](docs/GAME_DESIGN_BASELINE_RU.md), and [task board](docs/TASK_BOARD_RU.md) before planning. Later owner feedback supersedes archived milestones below. New APKs are separate clean installs, not mandatory migrations.

The GitHub repository is the single source for code and assets. The untouched v0.1.5 import is on `main` (commit `3c3f3070c18a5eaa74d9f78cb5b060793a07bc39`). Keep that branch stable. Overnight development is isolated in `overnight/v0.2`; `ci/android-debug` holds the independently validated baseline Android build. Do not merge or publish releases without the owner's decision.

## Established mechanics to preserve

- Portrait 1080×1920 design reference. Drag and drop units onto any of the 20 cells (HQ capacity remains unchanged); retain deployment positions when upgrading class level.
- Automatic battle, separate simulation and visualization, individual soldier health, controlled randomness; no player micromanagement in combat.
- Global level of each class, no purchase of individual copies, timed free camp recovery between battles (recruitment, healing and common supplies), HQ determines both field squad slots and separate camp personnel capacity. Garage recovery is currently aggregate.
- Six currently playable fictional classes: infantry, tank, APC, artillery, helicopter, aircraft. Only existing functional classes should be represented as playable; locked classes must not pretend to work.
- Upgrades (army development) and Development (base/HQ) are separate. Retain existing bottom navigation.
- Owner wants a maximum of six visible infantry figures per squad, with eventual actual strength up to 30. Do not silently reinterpret old research or change combat math. The exact HQ cap and costs beyond the current baseline, levels, unlock criteria, enemy waves and balance are unfinished decisions.

## Archived v0.2 milestone: mobile vertical slice / Art Direction

The owner approved temporary focus on visual quality instead of adding many new systems. Prioritize a working small slice ahead of mass content production. Art Direction candidates from UI/UX and Game Artist are distinct packs; both propose detailed pixel art at 96×96. The UI/UX Detailed B sample is available as a static side-by-side in-game comparison and has been rendered at 405×720 and 360×800. It is not owner-approved for production. Confirm on the actual phone before replacing the production pipeline. Preserve the current battle/deployment scale until tested. Original fictional assets; no copying game assets from other games.

### Past overnight priorities (26 December)
1. Maintain reproducible Android debug export with the same engine; verify all test files and APK signature.
2. Improve the playable existing loop and readability within the current UI, not a broad rewrite. Keep changes small, test each, and retain old gameplay compatibility. Prefer clear feedback, drag/drop usability, readable six-figure formation preview, and a meaningful rewards/upgrades flow only if the implementation is coherent and validated.
3. Test one infantry art sample in-context, not ten equipment levels or full army sprite production. Do not label static art as animated or phone-tested.
4. Record known limitations and exact decisions in repository documentation; leave unfinished mechanics explicitly out of scope.

## Current handoff

See `docs/TASK_BOARD_RU.md` for the PM/Artist/UI/UX/Balance/Dev responsibility split, gated task queue, and single-task template. See `docs/NIGHTLY_DEV_HANDOFF_RU.md` for the verified prototype scope and unresolved decisions. See `docs/NIGHTLY_PHONE_TEST_RU.md` for phone acceptance. Those v0.2 references are historical. For the current branch see `docs/V03_DEV_RU.md`; v0.3 has 16 waves, playable infantry I–III, tanks/APCs I–II, language settings, tutorial, and adaptive deployment navigation. Do not mislabel provisional balance as an approved final design.

## Verification and delivery

- Run `godot --headless --import`, then `godot --headless -s tests/<name>.gd` for `check`, `views`, `base`, `living`, `army`, `red_se`, `hq`, `progress_loop`, `campaign`, `deployment_save`, `campaign_e2e`, `vehicles`, `campaign_layouts`, `onboarding`, `localization`, `vehicle_growth`, `save_transfer`. Add targeted tests for any changed behavior.
- Check `.github/workflows/android-debug.yml` for the actual tested Android setup. CI temporarily sets ETC2/ASTC import and uses an isolated nightly package ID so stable installs are not replaced. Signing keys must not be committed. Debug builds are not production releases.
- Never claim a successful build until the Actions workflow is green and the APK artifact exists. Never claim manual phone testing without real evidence.
- Write narrow, reviewable commits. Include exact file paths, test results (pass/fail/not run), and remaining user-facing limitations when handing off.
- Preserve the user's existing assets and project decisions. No bulk rewrites, unrelated features, purchases, or public release.

## v0.3: owner-approved development (26 December)
Arman tested v0.2 on his actual Android phone and approved continuing. This branch is `dev/v0.3`; retain stable branches. Implement first playable tanks/APCs as fictional abstract units, authored wave layouts and visible HP, single wave title and paginated level selection, persistent navigation in deployment, story/tutorial and language switch RU/EN. Separate package com.klicon.frontline.v03 preserves earlier app data. Arman granted creative freedom for reversible ideas and asked for intermediate reports. Current v0.3 changes also include two optional vehicle level-II upgrades, four extra mixed-enemy waves, read-only inspection of squad HP, adaptive square cells in the five-column layout on both portrait formats, and optional validated local save transfer for future APKs. At 14:24 Yerevan Arman explicitly approved five columns with four rows per side; preserve old save coordinates and the separate HQ limit. Prototype stats, unlock milestones and UI proposals do not set final balance. All numerical game combat data is fictional, not real technical specifications. Final art direction, personnel representation, later HQ progression, classes, larger campaign and world map still need decisions. All feature branches are independent; integrate and validate in dev/v0.3 before delivery.


## v0.4 owner-tested v0.3 feedback (16:31, Yerevan)
Preserve dev/v0.3; current development dev/v0.4. Contextual onboarding independently per screen, no initial wave/upgrades tutorial before entering. Rank/experience derived from unique cleared waves, 100 per first victory; tank purchase eligible after 5, APC after 8, first-level prices 15/24 provisional; no auto ownership or use before purchase. Keep old earned vehicles when restoring/transferring v0.3. Show only playable/eligible upgrades, replace player-facing style test with stats and next-level info, no technical prototype wording. Hide locked World, unavailable facility interactions and player-facing shot count; consistent bottom safe-area navigation on all four active screens; no wave number badge. Base HQ facility uses briefcase icon, direct coin-gated purchase and visible growth upon upgrade. Do not sell upgrades without functional effects; medical, warehouse and other facility mechanics deferred. Existing 5×4 board, 16 campaign waves, HQ capacity and prior stable branches preserved. v0.4 separate package `com.klicon.frontline.v04` avoids transient-signature conflict. See docs/V04_DEV_RU.md.


## v0.5: обратная связь реального игрока (26 декабря)

Арман прошёл 16/16 в v0.4. Новая ветка `dev/v0.5`: более лёгкое начало, различающиеся формации, баланс игровой техники, высадка из БТР при 20 HP, имена отрядов и направление иконок, серые закрытые классы и условия покупки, сообщения о новых возможностях, развитие базы и медпункт. Не заменять стабильные ветки. Поддерживать перенос сохранения из v0.4; глава III, волны 17–24, дополнительно проверяется с импортом старого прогресса. См. `docs/V05_DEV_RU.md`.


## v0.6: обратная связь игрока (26 декабря 19:29)

Сделать первые 20 волн обучающими, с более мягким балансом и наградой за повтор, без экономического тупика. Связать штаб и звания, медицинское улучшение и штаб, отдельный резерв персонала и слоты поля, функциональные медпункт/склад/гараж, новые игровые классы и волны. Владелец хочет устанавливать каждую новую версию отдельно и тестировать с нуля; поддержку старых сохранений не удалять. Все игровые значения вымышлены, реальная спецификация не нужна. Подробности в `docs/V06_DEV_RU.md`.

## v0.7: обратная связь игрока (26 декабря 20:30)
Исходные решения восстановлены в docs/GAME_DESIGN_BASELINE_RU.md; новые уточнения имеют приоритет. Уроки ведёт офицер-наставник и требуют настоящих нажатий/перетаскивания. Общий запас расходуется игровыми действиями, при исчерпании — отступление. Штаб набирает, медпункт лечит, склад пополняется по времени вне боя; не подменяйте таймеры мгновенными начислениями. Ранги и улучшения не выдаются без пользовательских покупок; все показатели вымышленные. Сохраняйте отдельный APK для чистого старта, не трогайте прошлые ветки.
