# AI development workflow

User instruction recorded 2026-12-10. This is a project workflow supplement, not a change to the assistant system prompt. The user subsequently supplied Godot_Master_Prompt_v2.0.docx. A revised v2.1 Word document was generated and delivered in chat, updating conflicting step-by-step rules and adding batched execution and independent-verification requirements. That document is not a repository file; this supplement preserves the working rules locally.

- Complete coherent approved implementation slices rather than handing individual edits back to the user. Batch relevant inspection, implementation, automated tests and documentation where safe.
- Independently validate and test before requesting manual acceptance. Use automated interaction checks where feasible; startup and static validation are not interaction or rendering evidence. Report exact checks, failures, omissions and limitations.
- Request one concise manual acceptance pass after the slice is independently checked. Do not rely on the user to discover basic implementation failures.
- Isolate unsettled scope instead of blocking agreed work or silently inventing requirements.
- Protect real run saves and settings. Use isolated fixtures for tests and report any runtime-only application of existing preferences.
- Honor connector approval gates with exact arguments. Batch approvals only where the mechanism permits; never bypass gates. Commit, push, destructive operations, launches and main-scene promotion require their respective approvals.
- Do not claim unattended background work or promise work after the turn ends.
- Update completion records only from evidence; distinguish implemented, automated-verified and manually accepted.

Current handoff (2026-12-10): scroll navigation and Exit were manually accepted on an earlier revision. Folio/Mods/Quests are implemented, including explicit scripted Escape handling and scroll reset. Latest panel run: 57 checks, zero failures; current validation: 93 scripts, zero errors/warnings. Continue regression last passed 116 checks before the final help-text/scroll-reset patch, not after it. Real save/settings hashes were unchanged in that earlier combined regression batch. Visual/physical-input acceptance, resize behavior, export inclusion and full-project regression remain unverified. Stats and Inventory remain outside this slice. M9 remains open. See docs/STATUS.md for the dated evidence record.

## Cloud batch workflow (added 2026-12-14)

- GitHub main is the source of truth. Cloud agents clone, implement on a branch, run `.ci/run_tests.sh` with Godot 4.7.2 headless, and open a PR. GitHub Actions re-runs the suite on the PR.
- Josh reviews PRs and does one manual acceptance pass per milestone, instead of approving each step.
- Parallel agents get separate branches and file ownership. `scripts/menu/menu_preview.gd` has one owner at a time.
- docs/STATUS.md is working memory: append dated snapshots and never trim earlier ones.
- Visual, audio and physical-input acceptance stays on Josh's machine. Headless CI is logic evidence only.
