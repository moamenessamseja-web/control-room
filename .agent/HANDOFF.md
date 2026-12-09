# HANDOFF.md — current start point

1. Read gateway `.agent/README.md`, Engineering in Charge and Flutter CI skills, then target `AGENTS.md`, `.agent/README.md`, engineering rules and task card.
2. Main baseline includes T-04 PR #7 merge `fc851ac8cd99df57237b17263cb63b20e38545dd`, whose Build APK failed at Analyze.
3. PR #8 (`agent/seatD/T-04`) corrects the default-branch URL interpolation, removes unused `ownerAndName`, and adds focused regression tests. Wait for CI green before merging.
4. PR #9 (`agent/seatC/T-05`) implements the CI & Build Center. Its APK failure is inherited from T-04 main; keep the task lanes separate.
5. After PR #8 is green and merged, synchronize PR #9 branch with main and rerun all checks.
6. Never modify `pubspec.lock`; preserve app ID and existing architecture.
7. Device verification remains outstanding: owner must install the resulting APK and test real workflow listing and artifact download.
