# Regenerating HULL (UE4SS)

[![License: MIT OR WTFPL](https://img.shields.io/badge/License-MIT%20OR%20WTFPL-blue.svg)](#licensing)

[简体中文完整说明](README_zh-CN.md) · [下载 v1.2.0](../../releases/tag/v1.2.0)

《僚机计划》自动回血 MOD。默认在 HULL 低于 80 且受击约一秒后开始恢复，每秒回复 1 HULL，修到 80 停止，无单次出击额度。可在 config.ini 中自定义。

首次安装 UE4SS 请选 **All-in-One**，已有可用 UE4SS 4.0.0 请选 **Standalone**。中文说明涵盖参数、安装、停用、卸载和兼容性。


Regenerating HULL restores the local player's aircraft by 1 HULL per second when HULL is below 80. The first point is restored about one second after the most recent hit. Regeneration stops at 80 HULL and has no per-sortie budget.

## Default behavior

- Affects only the aircraft controlled by the local player.
- Starts regenerating when HULL is below 80.
- Restores 1 HULL per second, up to 80 HULL.
- Restores the first point about one second after the last observed hit.
- Has no regeneration budget.
- Does not revive an aircraft after native destruction has occurred.
- Uses Unreal game time, so pausing the game does not advance regeneration.
- Stops on mission success, mission failure, destruction, or pawn unload.

## Configuration

The supplied `config.ini` already reproduces the accepted default behavior. You do not need to edit it unless you want a different balance.

| Setting | Default | Meaning and accepted range |
| --- | ---: | --- |
| `trigger_below_hull` | `80` | Arm regeneration after HULL falls strictly below this value (`1`–`100`). |
| `start_delay_seconds` | `1.0` | Delay before the first repair tick after damage (`0`–`300`). |
| `tick_interval_seconds` | `1.0` | Time between later repair ticks (`0.1`–`60`). |
| `hull_per_tick` | `1.0` | HULL restored by each tick (`0.1`–`100`). |
| `repair_ceiling_hull` | `80` | Stop repairing at this value (`1`–`100`). Must be at least the trigger. |
| `Budget.enabled` | `false` | `false` gives unlimited repair; `true` enables a per-sortie budget. |
| `Budget.hull_per_sortie` | `30` | Total repair available per sortie when the budget is enabled (`0.1`–`10000`). |

The average repair rate is `hull_per_tick / tick_interval_seconds`. Once armed below the trigger, regeneration continues to the repair ceiling. This lets a player use, for example, a trigger of 40 and a ceiling of 70.

The file is read once when the Lua mod starts. Restart the game or restart all Lua mods from the UE4SS GUI after editing. Missing or invalid values fall back safely to built-in defaults and produce a `config warning` in `UE4SS.log`; valid settings in the same file remain active.

## Download and install

Choose **All-in-One** for a fresh Windows installation without UE4SS. Choose **Standalone** if UE4SS 4.0.0 already works with your game.

### All-in-One

Close the game. Extract the ZIP and merge its `ProjectWingman` folder into the Steam game installation root. Check that `dwmapi.dll` sits next to `ProjectWingman-Win64-Shipping.exe` in `ProjectWingman/Binaries/Win64/`. Launch the game. The mod is enabled by default. If a proxy DLL or UE4SS is already installed, use Standalone with the existing compatible setup.

### Standalone

Close the game. Copy `RegeneratingHealthUE4SS` into the existing `ue4ss/Mods/` directory. If upgrading this mod, retain your existing `config.ini`. In the existing `mods.txt`, add or set only `RegeneratingHealthUE4SS : 1` above the built-in keybind section.

## Verify installation

Launch the game and check `ue4ss/UE4SS.log` for `[RegeneratingHealthUE4SS] v1.2.0 loaded` and `config loaded`. In a sortie, take nonfatal damage below 80 HULL and verify that recovery stops at 80.

## Disable or uninstall

Close the game and set `RegeneratingHealthUE4SS : 0` in `ue4ss/Mods/mods.txt`. To remove the mod, delete its folder and remove its entry. If All-in-One introduced UE4SS and no other mod uses it, you can also remove the bundled `dwmapi.dll` and `ue4ss/` after backing up any settings you want to keep.

## Compatibility and conflicts

The mod uses reflected Blueprint class and property names, not fixed memory addresses. Small game updates are therefore likely to remain compatible, but a game update that renames or replaces the player pawn, HULL field, mission-state fields, or health system can require an update to this mod.

Version 1.2.0 includes a compatibility guard. If required properties cannot be read or a HULL write cannot be verified, the mod blocks all further writes for that sortie and records the reason in `UE4SS.log`. See `COMPATIBILITY.md` for details and update-report instructions.

Preliminary in-game testing by the maintainer has confirmed that this mod can run alongside [GA-10 Durability](https://github.com/Sian73/project-wingman-ga10-durability) when both mods are correctly enabled in UE4SS. However, comprehensive compatibility testing has not been completed. Both mods write to HULL when flying the GA-10, and their effects may interact.

Official game modifiers, including Glass Cannon, have not been tested with this mod. Avoid combining it with other untested regeneration, health lock, or damage-processing Lua mods. Compatibility reports are welcome via [GitHub Issues](https://github.com/Sian73/project-wingman-regenerating-hull-ue4ss/issues).

To enable both mods, use Standalone for the second mod if UE4SS 4.0.0 is already installed. Add or update the following entries in the existing `ue4ss/Mods/mods.txt`. Preserve all other entries and shared UE4SS settings.

```text
GA10Durability : 1
RegeneratingHealthUE4SS : 1
```

## Why I made this mod

Some of Sector D2’s longer Project Wingman missions lack reasonable mid-mission checkpoints. Having to replay a long stretch after a mistake made those sorties more frustrating than they needed to be. I made this mod to give players some room to recover and hope it takes some of that frustration out of the game.

Thanks to fairport for creating the [Regenerating Health Cheat Engine table](https://www.nexusmods.com/projectwingman/mods/349) and inspiring this mod.

<a name="licensing"></a>

## Authors, disclosure, and license

- Sian73 / PARALLAX: gameplay design, requirements, release decisions, and in-game acceptance testing.
- OpenAI Codex: Lua implementation and documentation under the project owner's direction.
- Inspiration acknowledgement: fairport (fairport2756), creator of Regenerating Health - Cheat Engine Table.

Generative AI produced the majority of this project's Lua implementation and documentation.

Sian73 / PARALLAX offers the original code, configuration, and documentation of Regenerating HULL under your choice of the [MIT License](LICENSE.txt) or the [Do What The Fuck You Want To Public License, Version 2](LICENSE-WTFPL) (WTFPL v2). See [AUTHORS.md](AUTHORS.md) and [PROVENANCE.md](PROVENANCE.md).

You’re welcome to use, modify, fork, and redistribute the mod under either license. If you choose MIT, include its copyright and permission notices in all copies or substantial portions of the software.

UE4SS and other third-party components in the All-in-One package retain their own licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
