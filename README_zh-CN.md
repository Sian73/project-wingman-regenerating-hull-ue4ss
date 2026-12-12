# 僚机计划自动回血 MOD（UE4SS）

[![License: MIT OR WTFPL](https://img.shields.io/badge/License-MIT%20OR%20WTFPL-blue.svg)](#licensing)

本 MOD 在玩家战机 HULL 低于 80 时，每秒恢复 1 HULL；最后一次受击约一秒后恢复第一点，修到 80 后停止，没有单次出击额度限制。

## 默认行为

- 只作用于本地玩家正在驾驶的战机，不修改 AI。
- HULL 低于 80 时启动，每秒恢复 1 HULL，修到 80 停止。
- 最后一次受击约一秒后恢复第一点，无总额度限制。
- 不会复活已经触发原生击毁的战机。
- 使用 Unreal 游戏时间，暂停时不推进回血。
- 任务成功、失败、击毁或飞行 Pawn 卸载后停止写入。

## INI 配置接口

MOD 文件夹内的 `config.ini` 已包含默认配置，安装后即可使用，无需修改参数。

| 设置 | 默认值 | 含义与范围 |
| --- | ---: | --- |
| `trigger_below_hull` | `80` | HULL 严格低于该值后启动本轮回血（`1`–`100`）。 |
| `start_delay_seconds` | `1.0` | 受击后到第一次回血的等待时间（`0`–`300` 秒）。 |
| `tick_interval_seconds` | `1.0` | 后续回血间隔（`0.1`–`60` 秒）。 |
| `hull_per_tick` | `1.0` | 每次回血量（`0.1`–`100`）。 |
| `repair_ceiling_hull` | `80` | 本轮回血停止值（`1`–`100`），不得低于触发值。 |
| `Budget.enabled` | `false` | `false` 为无限额度，`true` 启用单次出击额度。 |
| `Budget.hull_per_sortie` | `30` | 开启额度后，每次出击最多恢复的 HULL（`0.1`–`10000`）。 |

平均回血速度等于 `hull_per_tick / tick_interval_seconds`。只要曾低于触发值，本轮就会继续修到上限，因此可以设置为“低于 40 才启动，但修到 70”。

配置只在 Lua MOD 启动时读取一次。修改后请重启游戏，或在 UE4SS GUI 中重启全部 Lua MOD。文件缺失或某项无效时会安全回退到内置默认值，并在 `UE4SS.log` 写入 `config warning`；同一文件中的其他有效项仍会生效。

## 下载与安装

Windows 首次安装 UE4SS 的玩家请选择 **All-in-One**。已有可用 UE4SS 4.0.0 环境的玩家请选择 **Standalone**。

### All-in-One 完整包

关闭游戏。解压后，把包内的 `ProjectWingman` 文件夹复制到 Steam 游戏安装根目录并合并。确认 `dwmapi.dll` 与 `ProjectWingman-Win64-Shipping.exe` 同处于 `ProjectWingman/Binaries/Win64/`。启动游戏即可，MOD 默认启用。若已安装代理 DLL 或 UE4SS，请优先使用 Standalone 并保留已有兼容环境。

### Standalone 纯脚本包

关闭游戏。把 `RegeneratingHealthUE4SS` 文件夹复制到已有的 `ue4ss/Mods/`。升级本 MOD 时保留原有 `config.ini`。在现有 `mods.txt` 的内置按键段之前，只添加或修改本 MOD 的 `RegeneratingHealthUE4SS : 1` 启用行。

## 生效验证

启动游戏，检查 `ue4ss/UE4SS.log` 中是否出现 `[RegeneratingHealthUE4SS] v1.2.0 loaded` 和 `config loaded`。进入任务后，受非致命伤害降至 80 HULL 以下，验证战机恢复至 80 后停止。

## 开关与卸载

关闭游戏，在 `ue4ss/Mods/mods.txt` 中将本 MOD 改成 `RegeneratingHealthUE4SS : 0` 即可停用。卸载时移除该启用行及本 MOD 文件夹。如果 UE4SS 由完整包首次安装，且没有其他 MOD 需要它，备份想保留的配置后还可移除随包安装的 `dwmapi.dll` 和 `ue4ss/`。

## 游戏升级与兼容性

本 MOD 使用 Unreal 反射名称，不使用固定内存地址，所以小型游戏更新大概率不受影响。但如果更新重命名或替换玩家 Pawn、HULL 字段、任务状态字段或整个生命值系统，仍可能需要更新 MOD。

v1.2.0 保留兼容性保护：必需字段无法读取，或 HULL 写入无法验证时，本次出击会立即锁止全部写入，并把原因记入 `UE4SS.log`，不会盲目尝试修改未知对象。详细维护流程见 `COMPATIBILITY.md`。

经开发者初步实机测试，在 UE4SS 中正确启用两个 MOD 后，本 MOD 可以与 [GA-10 Durability](https://github.com/Sian73/project-wingman-ga10-durability) 同时运行，但尚未完成全面兼容性测试。驾驶 GA-10 时，两个 MOD 均会修改 HULL，其效果可能相互影响。

尚未验证 Glass Cannon 等游戏官方突变模式与本 MOD 同时启用时的表现。不建议与其他未经测试的回血、锁血或伤害处理 Lua MOD 同时使用。欢迎通过 [GitHub Issues](https://github.com/Sian73/project-wingman-regenerating-hull-ue4ss/issues) 反馈兼容性问题。

如需同时启用两个 MOD，在已有 UE4SS 4.0.0 的情况下，第二个 MOD 应使用 Standalone 独立包。在现有 `ue4ss/Mods/mods.txt` 中添加或修改以下启用项，保留其他条目及共享 UE4SS 设置。

```text
GA10Durability : 1
RegeneratingHealthUE4SS : 1
```

## 为什么做这个 MOD

Sector D2 设计的一些单次任务流程很长，却缺少合理的中途检查点。一次失误就得重打一大段，让我觉得有些烦躁。我做这个 MOD，是想给玩家多一点受击后挽回局面的机会，也希望它能减少大家游玩时因重复重打产生的烦躁。

感谢 fairport 制作的 [自动回血 Cheat Engine 作弊表](https://www.nexusmods.com/projectwingman/mods/349)，它给了这个 MOD 最初的玩法灵感。

<a name="licensing"></a>

## 作者、AI 声明与许可

- Sian73 / PARALLAX：玩法设计、需求定义、发行决策与实机验收。
- OpenAI Codex：在项目所有者指导下负责 Lua 代码实现与文档制作。
- 灵感致谢：fairport（fairport2756），Regenerating Health - Cheat Engine Table 的作者。

生成式 AI 产出了本项目大部分 Lua 实现和文档。

Sian73 / PARALLAX 免费发布本 MOD。对于本项目的原创代码、配置和文档，你可以任选 [MIT 许可证](LICENSE.txt) 或 [WTFPL 第二版](LICENSE-WTFPL)（Do What The Fuck You Want To Public License）。作者及来源信息见 [AUTHORS.md](AUTHORS.md) 和 [PROVENANCE.md](PROVENANCE.md)。

欢迎按所选许可证使用、修改、派生和再分发。如果选择 MIT，请在所有软件副本或软件的实质性部分中保留版权及许可声明。

完整包附带的 UE4SS 运行库及其他第三方组件仍遵循各自的许可证，详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
