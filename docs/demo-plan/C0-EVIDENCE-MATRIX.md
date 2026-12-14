# C0: Legacy M9/M10 evidence matrix

Prepared 2026-12-14 against `main` at `fb92842`. Each row tracks four kinds of evidence separately: implemented, automatically tested, manually accepted, and committed. Automated results come from the GitHub Actions run of `.ci/run_tests.sh` on that commit. Manual acceptance comes from `docs/STATUS.md` and session records.

## M9: menus, transitions, pause, settings, saves

| Item | Implemented | Automated (CI) | Manually accepted | Committed | Disposition |
|---|---|---|---|---|---|
| Panorama menu, Left/Right camera turns, mode heading | Yes | Startup only | Framing accepted as "good enough for now" | Yes | Close as prototype. D07 replaces it with the black-background/sprite design (Q07). |
| Scroll open/close (Tab, drag), Up/Down/Enter/click | Yes | Yes (panel test) | Yes (earlier revision) | Yes | Close |
| Explicit mode entry and return (F10, Resume/Discard) | Yes | Yes (host save/restore) | Yes | Yes | Close |
| Settings: volume, mute, fullscreen, reduced motion, persistence | Yes | Yes | Yes (save/data-control behavior) | Yes | Close |
| Run saves and Continue (Adventure/Tower/Crypt) | Yes | Yes: 1,839 M9 checks across 12 scripts and 1 scene | Yes | Yes | Close as prototype. D08 rewrites save rules per mode. |
| Folio, Quests, Mods supporting panels | Yes | Yes (150 checks, includes resize) | Yes (2026-12-14) | Yes | Closed |
| Panel resize and recenter | Yes | Yes (4 window sizes) | Yes (2026-12-14) | Yes | Closed |
| Pause-to-Settings, incl. failed-Apply recovery | Yes | Yes (422 checks) | Yes (2026-12-14) | Yes | Closed |
| Glossary included in exported package | Yes (export plugin) | ZIP byte-match verified once in the local session; not yet in CI | n/a | Yes | Carry to D10 as part of the build pipeline |
| Exported-package panel runtime test | No (timed out) | No | n/a | n/a | Carry to D10 |
| Dwell activation / living presentation | No | n/a | n/a | n/a | Move to D07 (depends on the new menu design) |
| Coordinated mode music | No | n/a | n/a | n/a | Move to D07 (Q12) |
| Stats and Inventory panels | No | n/a | n/a | n/a | Move to D03 |
| Main-scene promotion (menu becomes the main scene) | No | n/a | n/a | n/a | Carry to D09 or D10 |

## M10 (old roadmap: "Demo polish")

The old M10–M11 scope was two characters, placeholder art and audio, a bug pass, playtests and a demo build. Rev 0.3 replaces it: one character, finished presentation, and playtesting and release split into D04–D12.

**Disposition:** retire M10 as a milestone and map its contents to D04 (art), D07 (presentation), D10 (build and QA) and D11 (playtests). Nothing from M10 counts as accepted.

## Result

C0 closed on 2026-12-14 (D-045). Josh passed all three manual checks below and approved every disposition. M9 is **closed with carries** (glossary-in-export and exported-panel test → D10; dwell presentation and music → D07; Stats/Inventory → D03; main-scene promotion → D09/D10). M10 is **retired into the D-track**.

## How C0 was closed

1. Run the single manual pass listed below. It takes about 10 minutes in `res://scenes/menu/menu_preview.tscn`.
2. You approve the dispositions above.
3. M9 is then marked **closed with carries**, and M10 is marked **retired into D-track**, in STATUS.md and in the roadmap checklist.

### Manual pass (one sitting)

1. Open each of Folio, Quests and Mods. Check that text is readable, that the mouse wheel and scrollbar both scroll Folio, and that physical Escape and the Close button both dismiss the panel.
2. Resize the window smaller, then maximize it, with a panel open. The panel should stay on screen and centered.
3. Enter Tower, press F10, open Settings, and change volume. Press Escape: you should return to the pause dialog, with gameplay still frozen. Press Resume: gameplay should continue.
