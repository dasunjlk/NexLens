# Retrospective — SP01 (24 Nov – 7 Dec 2026)

Participants: Team Cyclops (Dasun, Pawani, Varminsiva, Isira)

## 1. Sprint results vs goal
- Sprint goal (from the sprint plan): UI demo running on mock data from the first day of the sprint, frozen contracts, backend base and dataset work started [Sprint Plan §3; sprint-01.md].
- Committed vs completed task IDs: Committed T007–T021 (15 tasks); all 15 tasks (T007–T021, including T020.1 and T020.2) merged into `develop` via PRs #112–#134.

## 2. What went well
- All five domains' mock result layouts, auth screens, camera capture shell, and grounded chat shell landed on Flutter with responsive phone/tablet layouts (`T018`–`T021`).
- Core contracts (`RouterOutput` v1 in `T007`, `PipelineRegistry` in `T014`), FastAPI proxy skeleton (`T016`), Supabase RLS/storage (`T015`), encrypted local DB (`T013`), barcode/product clients (`T011`–`T012`), on-device OCR (`T017`), and ML labelling/eval foundations (`T008`–`T010`) landed with automated CI gates.

## 3. What didn't go well
- CI and analyzer friction required follow-up fixes (coverage filtering for generated `.g.dart` files in #123, Flutter analyzer/Drift test cleanup in #133, and missing `types-Pillow` stubs in #134).
- Documentation updates (`docs/task.md` statuses, `docs/setup.md` TBDs, and `docs/changelog.md` headings) lagged behind PR merges and needed a dedicated closeout pass (#135).

## 4. Metrics
- Planned vs merged PRs; test coverage at sprint end; open defects: 15/15 SP01 tasks merged; CI passing on `develop` (`Secret scan`, `Flutter client >=80% coverage`, `ML >=80% coverage`, `Backend`); open defects: 0 CI blockers.
- Risk-register changes this sprint ([../../risks.md](../../risks.md)): TBD (team review).

## 5. Actions (owner + due before next sprint)
| Action | Owner | Due |
|---|---|---|
| Complete real-device smoke check and promote SP01 to `main` (#136) | Dasun | 2026-12-07 |
| Enforce `docs/task.md` status and `docs/changelog.md` updates inside each task PR | All | SP02 |

## 6. Process changes to adopt next sprint
- Update `docs/task.md` to `Review` in each feature PR and flip merged tasks to `Done` promptly on merge.
