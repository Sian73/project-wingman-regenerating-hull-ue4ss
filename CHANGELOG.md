# Changelog

## 1.2.0

- Added an external `config.ini` so players no longer need to edit Lua source.
- Added separate trigger and repair-ceiling settings.
- Added configurable first-tick delay, tick interval, and HULL per tick.
- Added an optional per-sortie repair budget that resets for each new player pawn.
- Added strict range validation, warnings, and safe built-in fallback values.
- Kept the accepted default gameplay unchanged: start below 80, first +1 after about one second, +1 every second, stop at 80, and no budget.
- Added offline parser and stubbed runtime regression tests for default and finite-budget behavior.

## 1.1.0 - release candidate RC2

- Added fail-closed compatibility checks for required Project Wingman properties.
- Added verified HULL writes and clear update-report diagnostics.
- Added the tested game, engine, and UE4SS baseline to startup logging.
- Added English and Simplified Chinese documentation.
- Added a compatibility policy and post-update smoke-test checklist.
- Corrected project provenance: fairport is credited as gameplay inspiration, not as an upstream code author.
- Added Sian73 / PARALLAX and OpenAI Codex role attribution plus Nexus AI-policy disclosure.
- Corrected the project MIT license copyright notice to Sian73 / PARALLAX.
- Default gameplay remains unchanged from 1.0.1: heal 1 HULL per second below 80, stop at 80, no budget.

## 1.0.1 - 2026-11-28

- Changed the default regeneration ceiling from 50 to 80 HULL.
- Kept the one-second healing cadence, 1 HULL per second rate, and unlimited budget.

## 1.0.0 - 2026-11-28

- Initial UE4SS reimplementation.
- Added local-player detection, game-time healing, mission lifecycle guards, and configurable regeneration values.
