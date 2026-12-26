# v0.3 — owner feedback (26 December 2026)

Arman played v0.2 on a physical phone and asked for a better first-run experience, language choice, playable tanks/APCs, meaningful enemy layouts, wave-picker pages and continuous Frontline navigation. The owner granted creative freedom for reversible ideas, with reporting. The source branch is `dev/v0.3`; the existing main and overnight/v0.2 builds remain intact.

## What is in this iteration
- First prototype tanks unlock after wave 4; APC after wave 6. They are distinct fictional units with original compact visual tokens, real drag/place and combat, and saved formation. Vehicles are level I only; crew/transport and later equipment levels are still future decisions. The result screen announces a newly unlocked class; the deployment counters distinguish infantry and vehicles.
- 12 authored formations, visible HP tiers (80/100/110/120), no new underlying combat formula. Local Godot 960-trial result: wins per 80 trials [76,80,69,74,78,56,80,69,80,80,73,80]; the recommended existing infantry-only development path can still complete the demo; real 15-battle end-to-end test passed. These are prototype values, not final balance.
- Frontline: single current wave label; after first victory the four-square selector lists 1–50 / 51–100 and locks unavailable waves. Bottom nav always present on deployment. Board compressed within the 1080×1920 design to keep all controls available in 9:16. Portrait layout and input tests passed.
- RU/EN settings persist independently of saved campaign progress. 7-step fictional story/tutorial with skip/replay and progress-safe handling for older saves.
- App package `com.klicon.frontline.v03` is intentionally separate to keep installed v0.2 intact, because ephemeral debug signing certificates are different. It has a new profile on the phone; code can read valid v0.2 schemas if imported by an authorized migration in the future. Do not uninstall older app to update.

## Evidence
Integrated candidate ec3294f8e66618d2e520d0b9bded528af05e7882 passed 15 regression suites and signed ARM64 APK CI run 51923844594. It did not yet include final visual polish, added language strings, or rebalanced tiers. The current iteration's CI must pass before sharing any new APK. Godot local regression of updated wave data, vehicle rendering, onboarding and locale passed. Real Android emulator test has been adapted for v0.3, pending completion. Physical phone V0.3 not tested.
