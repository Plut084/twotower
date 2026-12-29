# 双堡对阵

用 Godot 打开 [project.godot](project.godot)，按 F5 从主菜单运行。单机点击“开始对战”进入西街，在兵营调整卡组，点击蓝堡进入战场。战斗中点击蓝堡可暂回西街。数值规则见 [BALANCE.md](BALANCE.md)。

## 场景与节点

[主场景 court.tscn](scenes/court.tscn) 管理菜单、音乐和对局切换。下图省略部分界面控件，标有“运行时”的节点由脚本创建。

```text
Court
├─ Battle
│  └─ Front 或 Training（运行时，二选一）
│     ├─ Players
│     │  ├─ BluePlayer
│     │  └─ RedPlayer
│     ├─ Landscape
│     ├─ PixelField                   棋盘子场景
│     │  ├─ BlueCastle / RedCastle
│     │  ├─ BlueFormation / RedFormation
│     │  │  └─ Row1Col1 … Row3Col3    每方 9 格
│     │  │     └─ Soldier             部署时创建
│     │  └─ Effects / SpellEffects / Indicators
│     ├─ WestStreet                   西街子场景
│     │  ├─ Scenery
│     │  │  ├─ Valley
│     │  │  └─ Buildings
│     │  └─ FieldCamera
│     └─ HUD
│        ├─ Momentum / CardMotion / ActionBanner
│        ├─ Details / Result
│        └─ WestGate                  单机对战时创建
├─ MenuMusic
├─ Menus
│  ├─ Valley / Shade
│  └─ Page                            当前菜单、图鉴或兵营
└─ Duel                               运行时创建，处理联机
```

- [front.tscn](scenes/front.tscn) 组装对局。[front.gd](scripts/front/front.gd) 集中持有玩家、城堡、阵位、特效和 HUD 的引用。联机和战斗逻辑共用阵位编号，蓝方为 0～8，红方为 9～17。每方按从上到下、每行从左到右的顺序排列。阵型节点下只放阵位。
- [pixel_field.tscn](scenes/front/pixel_field.tscn) 管理棋盘坐标。棋盘震动会带动城堡、[士兵](scenes/unit.tscn)和特效，HUD 保持在屏幕坐标系。
- [west_street.tscn](scenes/front/west_street.tscn) 把街景和镜头放在同一场景中。街景偏移取自 `Scenery.position.x`。单机对战由 [Court](scripts/court/court.gd) 激活[西街控制器](scripts/front/street/west_street.gd)。首次出战才发牌。中途回街会暂停本局，兵营修改在下一局生效，重试沿用当前局的卡组。
- [training.tscn](scenes/training.tscn) 继承 Front，在 HUD 下增加 FocusMask、Coach、Briefing 和 Beacon。教学和联机都不启用西街镜头。

## 按功能查找文件

| 功能 | 目录 |
| --- | --- |
| 菜单导航、联机、图鉴与控件 | [scripts/court](scripts/court) 下的主脚本、`catalog/`、`ui/` |
| 对局流程、输入、行动、AI、军令和西街 | [scripts/front](scripts/front) 下的主脚本、`orders/`、`street/` |
| 阵位、单位、战斗界面基础控件 | [scripts/battle](scripts/battle) |
| 卡组、规则、法术和战术指令 | [scripts/cards](scripts/cards) 和 [resources](resources) |
| 棋盘特效、士兵、卡牌、界面和过场 | [scripts/presentation](scripts/presentation) 下的 `field/`、`units/`、`cards/`、`hud/`、`cinematics/` |
| 教学流程与高亮遮罩 | [scripts/training](scripts/training) 和 [shaders](shaders) |
| 贴图、过场背景与音频 | [assets](assets) |

## 验证

在项目根目录执行以下命令。将 `godot` 替换为本机 Godot 可执行文件路径。首次运行先导入资源。

```sh
godot --headless --import
godot --headless --script res://tests/battle_layout.gd
godot --headless --script res://tests/deck.gd
godot --headless --script res://tests/training_ui.gd
```

[联机测试](tests/duel.gd) 需要两个进程。在两个终端先后运行以下两条命令。两端都输出 `DUEL_OK` 表示完整对局通过。在两条命令的角色编号后都加上 `leave` 可检查中途退出。

```sh
godot --headless --script res://tests/duel.gd -- 0
godot --headless --script res://tests/duel.gd -- 1
```
