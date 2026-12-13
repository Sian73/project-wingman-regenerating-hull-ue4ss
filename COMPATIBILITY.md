# Compatibility and game-update policy

## Supported baseline

| Component | Tested baseline |
| --- | --- |
| Project Wingman | Steam build `16671873` |
| Unreal Engine | 4.27 |
| UE4SS | 4.0.0 (`30afe5ff`) |
| Operating system | Windows |

"Tested baseline" is not a promise that every later build is compatible. It identifies the exact environment against which a release was verified.

## Verification record for v1.2.0

- Sian73 / PARALLAX accepted the original v1.0.1 gameplay behavior in-game: healing starts about one second after damage, restores 1 HULL per second below 80, stops at 80, and has no per-sortie budget.
- v1.1.0 added guarded property reads, verified writes, diagnostics, and release documentation without intending to change gameplay behavior.
- v1.2.0 added the external INI interface. Its shipped defaults retain the accepted healing behavior. The maintainer confirmed the INI interface in-game, and parser and stubbed-runtime tests passed.
- v1.2.0 was published as a stable GitHub Release on 2026-12-11. Publication does not by itself establish that every focused regression scenario or both installation paths below was separately tested. Those checks remain documented for future regression and compatibility reports.
- Preliminary maintainer in-game testing has confirmed coexistence with GA-10 Durability when both scripts are enabled correctly; exhaustive combined-behavior testing remains outstanding.

## Coexistence with GA-10 Durability

Preliminary in-game testing by the project owner confirmed that Regenerating HULL and GA-10 Durability can run simultaneously when correctly enabled in UE4SS.

- Comprehensive coexistence testing has not been completed.
- Both mods write to HULL when flying the GA-10. Their effects may interact.
- Official game modifiers, including Glass Cannon, have not been tested with either script.
- Compatibility with other HULL-writing mods remains unverified.

Community compatibility reports are welcome via GitHub Issues.

## Why an update can break the mod

The mod does not use a fixed memory address. It locates the local player through Unreal reflection and reads or writes named Blueprint properties. This is more resilient than a Cheat Engine address scan, but the following internal names and behaviors are still dependencies:

- `WingmanPlayerController_C`
- `FlyingPawn_C`
- `g_Health`
- `g_IsDestroyed`
- `MissionCompleteFlag`
- `FailureFlag`
- `UGameplayStatics.GetTimeSeconds`

An update can require a patch if one of these is renamed, removed, moved to a different class, changes type, or gains different semantics. An Unreal Engine upgrade can also require a new UE4SS build even when the game-facing names stay the same.

## Failure behavior

Version 1.2.0 is designed to fail closed:

1. It writes only to the currently controlled `FlyingPawn_C` instance.
2. It requires valid numeric HULL and explicit non-terminal mission flags before healing.
3. It verifies every HULL write by reading the property back.
4. If a required property access throws an error or a write cannot be verified, it stops all writes for that sortie and logs `compatibility guard blocked all HULL writes`.
5. If the player class can no longer be found, the mod remains idle and does not fall back to raw memory access.

This reduces the chance of corrupt behavior after an update, but it cannot guarantee that an incompatible engine/plugin combination will never crash. UE4SS itself must support the updated game engine.

## Post-update smoke test

After every Project Wingman or UE4SS update:

1. Back up `ue4ss/Mods/mods.txt` and the mod folder.
2. Enable only this gameplay Lua mod for the first test.
3. Start a campaign mission with a normal aircraft.
4. Confirm the log reports `v1.2.0 loaded`, `config loaded`, `player flight pawn`, and `sortie detected`.
5. Take non-fatal damage below 80 HULL and confirm the first +1 occurs after about one second.
6. Confirm regeneration stops at 80 and does not continue during pause.
7. Confirm destruction, mission success, mission failure, and restart stop or reset the sortie correctly.
8. Repeat one mission in Frontline 59 and one Conquest sortie when those modes are available.
9. Search `UE4SS.log` for `compatibility guard`, `pawn scan error`, and `health update error`.

Do not mark a new game build compatible based only on reaching the main menu.

## v1.2.0 focused regression checklist

Use this checklist when reproducing issues or revalidating v1.2.0 on build `16671873`, with other HULL-writing Lua mods disabled. This is a test procedure, not a claim that every item has already passed:

1. Leave `config.ini` at its shipped defaults and confirm the `v1.2.0 loaded`, `config loaded`, player-pawn, and sortie log lines.
2. Take non-fatal damage below 80 and observe at least three consecutive +1 HULL ticks beginning after about one second.
3. Confirm healing stops at 80 without a `compatibility guard` or `config warning` message.
4. Pause during a healing interval and confirm no accumulated catch-up heal occurs.
5. Test one temporary custom configuration: trigger `40`, ceiling `70`, delay `5`, interval `2`, amount `3`, budget enabled with `5`. Confirm only +3 then +2 are restored during that sortie and a new sortie resets the budget.
6. Restore the shipped `config.ini`, end or restart the mission, and confirm the old sortie stops writing.
7. Search the complete log for `compatibility guard`, `pawn scan error`, `health update error`, and unexpected `config warning` lines.

Record the game build, enabled mods, observed results, and log evidence before declaring a particular configuration verified. The existing v1.2.0 release is already published; this checklist is retained for regression and maintenance, not as a pending release gate.

## Information required for an update report

Attach or paste:

- Project Wingman store and build number
- UE4SS version and commit, if shown
- Game mode and aircraft
- Whether the game reaches the menu and mission
- `ue4ss/UE4SS.log` from a clean reproduction
- Other enabled gameplay Lua mods
- Mod version(s)
- Game difficulty and active official modifiers
- Relevant Regenerating HULL configuration values
- Observed behavior and steps to reproduce

Remove unrelated personal paths from the log if desired, but keep the complete lines containing `[RegeneratingHealthUE4SS]` and surrounding Lua errors.

## Maintainer workflow for a breaking update

1. Confirm that an official or game-specific UE4SS build supports the game's new Unreal Engine version.
2. With the UE4SS developer package, generate a `.jmap` reflection dump for the updated game.
3. Search the dump for the required controller, pawn, HULL, and mission-state names listed above.
4. If a name moved or changed, update only the detection/property access layer before changing healing behavior.
5. Compare old and new property types and default values; do not assume a renamed numeric field still means HULL.
6. Run the complete smoke test with other gameplay Lua mods disabled.
7. Publish compatibility for the exact new game build only after the log and gameplay checks pass.

UE4SS 4.0.0 can include Blueprint-generated classes and properties in `.jmap` dumps, making this the preferred update-diff method instead of guessing offsets.
