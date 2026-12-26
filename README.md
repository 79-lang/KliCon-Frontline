> **v0.3 development — 26 December 2026.** Current branch is `dev/v0.3`, following Arman's physical-phone feedback on v0.2. The tested source is [bd9d7ca](https://github.com/79-lang/KliCon-Frontline/commit/bd9d7cad1a597e13ae117244feea3550ab3e1dbb). [ARM64 APK](https://github.com/79-lang/KliCon-Frontline/actions/runs/51925233515/artifacts/17903038796) · [38 actual Godot portrait screenshots](https://github.com/79-lang/KliCon-Frontline/actions/runs/51925233515/artifacts/17903197175). 15 regression suites and 1280 seeded fights, 16 first victories in 21 actual Godot battles including loss/replay. Separate package `com.klicon.frontline.v03`; install side-by-side, not an update of v0.2 debug signature. Physical Android v0.3 still untested.
>
> New: first-run bilingual story/tutorial, persistent settings RU/EN, single wave title, 50-level paginated chooser after wave 1, deployment navigation, 16 authored waves with 4 mixed-enemy chapter-II levels, first level tanks/APC unlock on wave 4/6, class-specific HP and visible unit type. [v0.3 handoff](docs/V03_DEV_RU.md). The older v0.2 notes below remain for comparison.

> **Nightly v0.2 — experimental Android branch.** The stable v0.1.5 README below is retained for comparison; its descriptions of reset, class rail, and upgrade layout are superseded in this branch.
>
> **Last verified gameplay build (26 Dec 2026, 06:35 Yerevan):** [download NIGHTLY APK ZIP](https://github.com/79-lang/KliCon-Frontline/actions/runs/51884584736/artifacts/17886759748), commit `ef4044a325ff798bf797f41ccbe180a329f5e86e`. Eleven regression suites, 960 seeded campaign battles and complete real-outcome Godot campaign passed; 22 graphical desktop captures succeeded; signed ARM64 APK 0.2.0-nightly / code 7 verified. A physical Android phone test is still needed.
>
> - Upgrades now shows six horizontal class rows, icons, level segments, coin total and locked states on a single screen. Prices continue to be preliminary.
> - Frontline uses a bottom-up two-column layout and only shows playable classes; the reset button has been removed; existing placement and drag-to-remove still work.
> - Tap the Infantry row in Upgrades to compare the original 64×64 sprite and **UI/UX Detailed B 96×96** candidate (not yet final). There are six figures in a 174×174 cell at deployment frame 55.3 and battle frame 41.216. The preview is static, in-game, on the forest background; live animations are unchanged.
> - The nightly APK has a separate application ID `com.klicon.frontline.nightly` and temporary debug signature; it does not replace the usual app or the baseline debug APK. A new nightly APK signed by a different key may not install as an update to an older nightly.
>
> - Fresh nightly profile starts with 10 coins and three level-I infantry squads; the first victory earns 11, buying level II costs 21, and repeat wins currently give no coins. Actual purchase preserves existing deployment and saves atomically. Old schema-1 profiles keep level II; previously saved valid levels/coins are preserved. Subsequent first-win rewards are 12 and 13. Debug controls are not active on Android.
> - Development is a separate screen (HQ icon, capacity and visible locked future base facilities). Experimental HQ I→II costs 49 coins and increases capacity from 3 to 4, without deleting units. It becomes affordable after wave 8 using the suggested purchase order. Do not interpret this as a balanced complete economy.
>
> - Twelve experimental campaign waves, with accessible three-tab sliding navigation. Infantry III costs 39 coins, contains three soldiers, and is affordable after wave 4 if Infantry II was purchased after wave 1. HQ II is affordable after wave 8; add the fourth squad by dragging to an empty cell. First-wave victory rate was 76/80 in the independent seeded Godot test. Default formation, the recommended purchase path and no replay rewards were tested. Wave-by-wave victory counts out of 80: 76, 80, 78, 58, 76, 76, 72, 69, 79, 79, 74, 72. These are sample outcomes, not a guarantee of player wins. The initial three enemy compositions remain as before; provisional per-wave enemy HP values use the existing squad body override rather than changing combat equations. Waves 2–3 are easier and wave 4 notably harder; balance remains experimental. The underlying combat simulation and player base stats are unchanged.
>
> - The result screen now offers a shortcut to the next affordable infantry or HQ upgrade, and shows the current coin balance. Deployment displays coins. No extra reward is given for a loss or repeat, and the shortcut doesn't purchase anything automatically.
> - [Nine actual Godot-rendered portrait screenshots](https://github.com/79-lang/KliCon-Frontline/actions/runs/51854514686/artifacts/17874907389) (405×720 via graphical Xvfb, not a mockup or Android screenshot). Visual inspection confirmed that the key labels and navigation fit at phone-like width. The 96×96 B sample is richer in the 4× closeup; at the real battle scale the difference is subtle. Both fit in a six-figure group. Keep current battle sprites until the owner tests and approves the art. The PC capture contains Development debug buttons that are hidden on Android.
>
> - The infantry row now contains a dedicated right-hand price button; tapping the rest of the row opens the art preview. Both infantry and HQ purchases require confirmation showing the old and new levels, capacity/count, price and remaining coins. Cancelling, tapping outside, insufficient coins, and failure to write a save do not spend money. The result-screen shortcut explicitly says what to improve. [Ten updated graphical captures](https://github.com/79-lang/KliCon-Frontline/actions/runs/51857838507/artifacts/17876881302), including the confirmation dialog.
>
> - Deployment cells and unlocked classes now persist between launches in the existing schema-3 profile (optional `deployment` field). A deliberate empty army remains empty; battle cannot start without units. Missing legacy placement restores the normal starter formation. Malformed placement falls back safely without changing valid coins, HQ, levels or cleared waves. A failed save leaves the previous formation in memory and on disk. Every paid upgrade stores level, balance and deployment as one transaction. The restart, migration, invalid data, empty and failed-save paths passed `tests/deployment_save.gd`.
>
> - Frontline now gives a short context-sensitive deployment hint; with no units, the fight button explains that units must be placed. The removal zone fades in/out (140 ms), highlights red only while the unit is hovering over its actual drop target, and uses exactly the same rectangle for display and input. The final prototype victory clearly labels all 12 waves complete; replay remains free. The base HQ info directs the player to Development.
> - [Eleven actual rendered screenshots](https://github.com/79-lang/KliCon-Frontline/actions/runs/51864544310/artifacts/17878549619), including removal and purchase; visual inspection confirmed the new row-price button, confirmation dialog and removal target fit at 405×720. Android phone operation is not yet tested.
>
> - The full 12-wave progression was run through actual Godot battle results, touch input, confirmed purchases and file reloads, not injected fake victories: one initial deliberate loss, 12 first clears, one repeat victory; 14 battles total. Final wallet 99 coins, infantry III, HQ II, four deployed squads, all 12 waves saved after relaunch. That is one deterministic tested route, not a guarantee of any individual player's outcomes. Results now explain how to recover from a loss and can offer an already affordable upgrade without changing rewards or combat stats.
>
> - [22 graphical captures in two resolutions](https://github.com/79-lang/KliCon-Frontline/actions/runs/51871336798/artifacts/17882085535) at 405×720 and 360×800, with real touch-event navigation. Both retain the 1080×1920 design and keep controls inside the screen; the taller aspect ratio intentionally has upper/lower margins rather than stretching the board. Art preview, purchase confirmation, results and bottom navigation were visually inspected. Android safe-area conversion is bounded to the viewport and checked in a seventh layout, including invalid area fallbacks. The installed package reports version 0.2.0-nightly / 7, separate from the baseline app. An actual Android 15 x86_64 emulator smoke test then succeeded at 05:45: installed and launched a separate emulator-only APK, real taps advanced from base to a battle result, process stayed foreground. The system first-run fullscreen notice obscured the top of those screenshots. [Evidence](https://github.com/79-lang/KliCon-Frontline/actions/runs/51879001362/artifacts/17884901588). The delivered ARM64 phone APK is not itself emulator-tested or physically phone-tested; the application/game code is the same.
>
> - Added an original shield/chevron launcher icon and navy startup screen in the project's existing navy/gold/blue palette; no production battle art replaced. Clean actual Android 15 x86_64 emulator run at 06:06: normal fullscreen notice dismissed, base → Frontline → first victory (+11/21 coins) → confirmed infantry II purchase → force-stop/relaunch. The debug app's genuine JSON profile showed wave 1 cleared, 0 coins, infantry II, HQ I, three placed squads; byte-for-byte identical after relaunch. [Eight real emulator screenshots and logs](https://github.com/79-lang/KliCon-Frontline/actions/runs/51881155704/artifacts/17885843195). This is the same game code but separate x86_64 test package, not physical testing of the delivered ARM64 APK.
>
> - Bottom navigation marks affordable Infantry and HQ upgrades with a small arrow, and Frontline shows the upcoming wave number (checkmark when all 12 waves are cleared). These indicators have no effect on input, purchase, or combat. Assertions check initial, affordable, and purchased states. [22 actual screenshots](https://github.com/79-lang/KliCon-Frontline/actions/runs/51884584736/artifacts/17887436731) and all eleven regression suites passed. The SVG launcher icon is retained, but the initial boot screen is now plain navy because Godot only accepts PNG as a boot-splash image.
>
> - **Latest Android emulator verification (07:06 Yerevan):** the same final gameplay code, with a separate x86_64 test package, passed real Android 15 touch interactions: first victory, confirmed Infantry II purchase, force-stop/relaunch, drag an existing squad to an empty cell, remove it, re-place it from the rail, and relaunch with the identical new placement. Wallet, level, HQ, and cleared wave stayed unchanged during the formation edits. [12 actual Android screenshots and genuine saved profiles](https://github.com/79-lang/KliCon-Frontline/actions/runs/51887461545/artifacts/17888721455). No physical ARM64 phone test yet.
>
> - **Visual acceptance evidence (08:13 Yerevan):** the final code was also opened at both 720×1600 (20:9) and 720×1280 (9:16) on Android 15 x86_64; the static A/B preview and base/HQ screens were visually inspected, and opening them did not change the saved profile. The 96×96 sample is more detailed in the 4× zoom but at battle scale the advantage is subtle; the owner must choose. [16 actual Android screenshots and profile evidence](https://github.com/79-lang/KliCon-Frontline/actions/runs/51894332182/artifacts/17891336247). A previous fresh emulator run timed out while launching, so the smoke workflow now has bounded process-start polling and collects failure diagnostics; the subsequent full run passed. No source/gameplay changes after the signed ARM64 export.
>
> **Next:** owner tests the attached ARM64 phone APK and approves art direction before broader art or new classes.

# KliCon Frontline · 0.1.5 · Animated Combat & Army Management

### Запуск
Распакуйте ZIP в отдельный каталог. В Godot 4.8 Standard укажите project.godot через Import и дождитесь импорта. F5 открывает базу. Для сети и Python игровых зависимостей нет. В комплекте исходники, APK не включён. Android ARM64, com.klicon.frontline, versionCode 6. Сборка через Actions требует настройки ключа. На телефоне эта версия ещё не проверена.

Если планируете возвращаться к старой версии, перед первым запуском скопируйте %APPDATA%\Godot\app_userdata\KliCon Frontline\frontline.json в другую папку. Схемы 1 и 2 переводятся в 3 с HQ 1, сохранением монет, пройденных волн и существующих допустимых уровней. Обратной миграции нет. При новом запуске расстановка заново заполняется тремя отрядами текущего уровня. Переключение уровня в текущем сеансе сохраняет позиции. В бою изменения заблокированы.

### Ручная проверка

1. Начальное состояние новой игры — 100 монет, штаб 1, пехота II. На Frontline размещены 3/3 отряда, 6 бойцов, 0 свободных мест. Держите отряд 180 мс и тяните на левую полосу на высоте своей половины поля. Верните его из золотой кнопки в пустую клетку. Проверьте перенос при полном составе.
2. В отладочном запуске F1/F2 переключают пехоту I/II. F3/F4 понижают и повышают штаб вне боя. Если редактор перехватывает клавиши, включите отдельное игровое окно. Уровни сохраняются. Штаб нельзя понизить ниже уже занятой вместимости. При HQ 10 заполните все 16 клеток, нажмите F1 и F2 и проверьте те же клетки с 16 и 32 бойцами. Сброс возвращает три отряда.
3. На базе нажмите Upgrades. При II следующего игрового уровня нет. F1 открывает предпросмотр перехода I → II. Цена 21 взята из исследования 0.2.2 и носит справочный характер. Отладочная кнопка повышает уровень бесплатно. Доступность тестового перехода не зависит от монет. Кнопки −/+ меняют штаб в отладке. Пять закрытых классов открывают справку. Реальные покупки отсутствуют.
4. Запустите волну 3. Сравните направление синего и красного бойца, опору ног и положение вспышки. В плотном строю оцените компактные карточки с численностью и HP. Боевые потери не переносятся в следующий бой.
5. Откройте FormationPreview.tscn и нажмите F6. Сетка показывает девять вариантов. Затем откройте tests/ArmyLab.tscn через F6. Это отдельный эксперимент без чтения и записи профиля. Клавиши верхнего ряда 3, 4 и 6 задают число стрелков вне боя. Старт лаборатории — волна 3, штаб 10, три отряда по три. F5 возвращает основную игру. В экспортируемой игре лаборатория исключена.

### Данные и графика

- data/headquarters.json — вместимость по уровням. data/army.json — классы и стартовые уровни. data/upgrades.json — доступные предложения с требованиями и необязательной ценой. combat/upgrades.gd — проверка и тестовое применение. combat/progress.gd — миграция и запись профиля.
- data/rules.json — прежние бойцы, оружие и волны, без старых лимитов. combat/formation.gd разделяет проверку игрока и общую геометрию. Тестовые смещения по двум осям задаёт tests/lab_data.gd, в основных отрядах I–II остались прежние координаты.
- ui/art_catalog.gd подключает существующие Blue NE и Red SE. Для расширения создайте art/optional/Blue.tres и Red.tres с дополнительными клипами. Имена Idle_SE, Walk_SE, Aim_SE, Shoot_SE для синего, суффикс NE для красного. Возможны Hit и Death с суффиксом направления или без него. В data/presentation.json задайте anchors и muzzles по ключам Blue.Shoot_SE, Red.Shoot_NE и т. д. Отсутствующие ракурсы заменяются базовыми. Дополнительные пиктограммы размещаются в art/optional/ под именами tanks.png, apc.png, artillery.png, helicopters.png, aircraft.png. До их поставки доступны силуэты.

### Проверки

В корне проекта после импорта выполните в PowerShell при наличии godot в PATH.

```powershell
foreach ($name in 'check','base','views','living','army','red_se','hq','load_test') {
    godot --headless -s "tests/$name.gd"
}
```

Для 3000 сравнений с Python запустите в cmd.exe:

```
python tests/reference.py 1000 > cases.jsonl
godot --headless -s tests/compare.gd -- cases.jsonl
```

Отчёт load_test измеряет только CPU симуляции, включая поиск цели. Сценарий 256 стрелков добавляет размер группы 8 только внутри измерения. Время не является оценкой FPS телефона.
