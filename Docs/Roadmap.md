# RetroFPS roadmap

Two tracks, worked in the order below and approved one stage at a time:

- **V**: the 2.5D sprite visuals (standards in `VisualStyle.md`).
- **T**: the TrenchBroom level workflow.

Suggested order: V1 → V2 → T1 → V3 → V4 → T2 → V5 → V6 → T3 → T4 → V7 → T5 → T6 → T7. You chose to do V5
before T2.

Each stage ends with the validator, a code review for code-heavy steps, and your playtest. The next stage starts
only when you approve it. Defects found along the way go in Known issues in `Architecture.md`.

## Completed milestones

| Stage | Content | Status |
|---|---|---|
| V1 | Static sprite pickup (`MediumHealthPickupSprite`) | Completed, playtested 15 Dec 2026, committed |
| V2 | Pooled animated explosion (`RocketImpactSprite`) | Completed and committed |
| V3 | Enemy visual adapter (`EnemyVisual`, 3D implementation only, no visible change) | Completed and committed |
| V4 | One single-direction animated sprite enemy (`GruntSprite`) | Completed and committed (`bf1241b`) |
| V5 | Directional enemy animation | **Completed and editor-tested** (18 Dec 2026) |

**V5 parts**

| Part | Status |
|---|---|
| Directional sprite system: 1, 5 or 8 views, mirroring, named by the viewer's position (`EnemyVisualSprite.view_count`) | **Approved** |
| Reusable SpriteFrames builder (`SpriteSheetFramesBuilder` + `Classes/Editor/BuildSpriteFrames.gd`) | **Completed** |
| Directional test scene (`Scenes/Tests/DirectionalSpriteTest.tscn`) | **Completed** |
| TestDummy placeholder art on `GruntSprite`; the V4 `TestEnemy` art removed | Completed |

TestDummy is temporary placeholder art. It stays until you explicitly ask for it to be replaced with your own
original artwork.

## Future proposals

These are proposals, not commitments. Each one is planned and approved before work starts.

| Stage | Proposal | Status |
|---|---|---|
| V6 | First-person 2D weapon viewmodel | **Next proposed stage.** Not started; needs a plan and your approval |
| V7 | Broader sprite visual rollout | Proposed |
| T1 | TrenchBroom workflow cleanup and dedicated TestMap | Status not recorded; please confirm |
| T2 | Entity workflow and moving platform | Status not recorded; please confirm |
| T3 | Point entities, pickups, enemies and navigation | Proposed |
| T4 | EntityLinks, PlayerInteractor and trigger entities | Proposed |
| T5 | Generic Mover, doors and platforms | Proposed |
| T6 | Damage types, radius damage and breakables | Proposed |
| T7 | Teleporters, push mechanics, secrets, environmental effects and other Build-style features | Proposed |
