# Regenerating HULL (UE4SS) v1.2.0

First public release for Project Wingman, with an in-game verified INI configuration interface.

## Gameplay

- Restores 1 HULL per second when the local player's HULL is below 80.
- Stops at 80 HULL.
- First point returns about one second after the most recent hit.
- No per-sortie regeneration budget.
- Uses game time and does not revive an aircraft after native destruction.

## Configuration

- Works immediately with the accepted 80-HULL default profile.
- External `config.ini`; no Lua source editing required.
- Separate trigger threshold and repair ceiling.
- Configurable first-tick delay, tick interval, and HULL per tick.
- Optional per-sortie repair budget with automatic reset for a new player pawn.
- Strict validation and safe built-in fallback values with log warnings.

## Compatibility

- Tested baseline: Project Wingman Steam build `16671873`.
- Requires UE4SS 4.0.0.
- Uses Unreal reflection instead of fixed memory addresses.
- Stops HULL writes and logs a compatibility message when required properties are unavailable or a write cannot be verified.

- Preliminary in-game testing confirmed coexistence with GA-10 Durability when both mods are correctly enabled in UE4SS. Comprehensive testing remains incomplete, and both mods may interact when writing HULL.
- Official game modifiers, including Glass Cannon, remain untested. Community compatibility reports are welcome via GitHub Issues.

## Installation

- **All-in-One** is pending confirmation of the redistribution notices required by embedded UE4SS dependencies.
- **Standalone** installs into an existing UE4SS 4.0.0 environment. Keep your existing UE4SS settings, other mods' enablement, and any custom Regenerating HULL configuration.
- See the bundled English or Simplified Chinese README for copying, verification, and removal. Verify the Standalone ZIP against `SHA256SUMS.txt`.

The project owner verified core gameplay and INI configuration in-game. Package integrity and matching gameplay files passed static checks. Separate clean-environment installation tests were not run and were waived by the project owner.

## Credits and disclosure

- Sian73 / PARALLAX: gameplay design, requirements, release decisions, and in-game acceptance testing.
- OpenAI Codex: Lua implementation and documentation under the project owner's direction.
- Gameplay inspiration: fairport/fairport2756's Regenerating Health - Cheat Engine Table. No code or asset from that mod is included.

Generative AI produced the majority of the Lua implementation and documentation. See `PROVENANCE.md` for the complete statement.
