# 双堡对阵

用 Godot 打开 [project.godot](project.godot)，按 F5 从主菜单运行。单机点击“开始对战”进入西街，在兵营调整卡组，点击蓝堡进入战场。战斗中点击蓝堡可暂回西街。

## 回合补牌

双方各拿 4 张起手牌。换牌确认后蓝方先补 1 张，红方首次行动时也补 1 张。此后每次轮到己方行动，自动免费补 1 张。手牌已满 6 张或无牌可抽时跳过。主动抽牌另计战势。

## 战势火种

手牌上方每团火代表 1 点战势。蓝火和红火各归一军，中央的**均衡之火**由两军共用。借火能抢占先机，也会给敌军反攻的力量。你每借一团，敌军下次行动就多 1 点战势。

行动时先消耗己方战势，不足时自动借用均衡之火，每个行动阶段最多借 3 团。火种用尽后仍可进行免费行动。点击「结束行动」才换手，届时均衡之火重新燃起，未用的火种不累积。

中央每熄灭一支火炬，等待行动的一方就多一团本方颜色的火。轮到己方行动时，保留已蓄的火种，再逐一点亮 2 点基础战势。首回合从换牌结束后开始恢复。每名存活的辎重兵再运输 1 点，火种随物资抵达依次点亮，总计最多 5 点。联机时由主机同步借火数量和运输结果。

每击破一名敌方辎重兵，击杀方缴获 1 点战势。缴获与本次行动的消耗一起结算，最多持有 5 点战势。缴获不会恢复已用的均衡之火。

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
├─ StreetMusic                        《蓝堡灯下》口琴变奏，整曲循环
├─ BattleMusic                        《雾境守望》V3，整曲循环
├─ ButtonAudio                        按钮点击音效
├─ Menus
│  ├─ Valley / Shade
│  └─ Page                            当前菜单、图鉴或兵营
└─ Duel                               运行时创建，处理联机
```

- 主菜单和[后街配乐《蓝堡灯下》口琴变奏](assets/audio/lanterns_harmonica.ogg) 共享 15 秒的乐句结构。切换时从目标曲上次所在乐句的相应拍点接入，交叉淡化 2 秒。后街曲全长 75 秒。
- [战斗配乐《雾境守望》V3](assets/audio/mistwatch.ogg) 全长 2 分钟。确认镜头移动方向后就开始过渡。进入战场时原曲用 1.58 秒淡出，战斗曲延迟 0.25 秒后用 2.3 秒淡入。离开战场时先淡出战斗曲，0.68 秒后引入目的地音乐，两曲各自淡化 1.85 秒。
- [Court](scripts/court/court.gd) 管理切换，[播放器](scripts/court/menu_music.gd) 在淡出完成时记录进度，战场往返时在本次运行内续播。快速折返时沿用还在播放的实例。图鉴、兵营、暂停和设置不换曲。三首音乐共用音量设置，整曲循环时不重新淡入。
- [front.tscn](scenes/front.tscn) 组装对局。[front.gd](scripts/front/front.gd) 集中持有玩家、城堡、阵位、特效和 HUD 的引用。联机和战斗逻辑共用阵位编号，蓝方为 0～8，红方为 9～17。每方按从上到下、每行从左到右的顺序排列。阵型节点下只放阵位。
- [pixel_field.tscn](scenes/front/pixel_field.tscn) 管理棋盘坐标。棋盘震动会带动城堡、[士兵](scenes/unit.tscn)和特效，HUD 保持在屏幕坐标系。
- [west_street.tscn](scenes/front/west_street.tscn) 把街景和镜头放在同一场景中。街景偏移取自 `Scenery.position.x`。单机对战由 [Court](scripts/court/court.gd) 激活[西街控制器](scripts/front/street/west_street.gd)。首次出战才发牌。中途回街会暂停本局，兵营修改在下一局生效，重试沿用当前局的卡组。
- [training.tscn](scenes/training.tscn) 继承 Front，在 HUD 下增加 FocusMask、Coach、Briefing 和 Beacon。教学和联机都不启用西街镜头。

## 按钮音效

[ButtonAudio](scripts/court/ui/button_audio.gd) 只为标记为 `Kind.BUTTON` 的按钮播放通用音效。菜单按钮由 `court.button()` 标记，战场和教程的按钮由 `decorate()` 标记。按下时播放 `default_down`，确认时播放 `default_sound`，两声至少间隔 35 毫秒。移出取消时只响第一声。音量由 `Court/ButtonAudio.volume_db` 控制，独立于背景音乐。

兵营的入口按钮、加减、恢复默认、保存和返回按钮都使用通用两段音效。`Court/ButtonAudio` 另有三个默认留空的音效槽。手牌、换牌、牌库和图鉴卡片使用 `card_sound`，兵营建筑的点击区域使用 `barracks_sound`，其他建筑和城门的点击区域使用 `hotspot_sound`。未分类的控件默认静音。每个槽都可以单独指定不循环的短音效。

在创建按钮时按需调用以下接口，重建页面时会重新应用。

```gdscript
ButtonAudio.set_kind(button, ButtonAudio.Kind.BUTTON) # 为自建按钮启用通用音效
ButtonAudio.set_sound(button, special_sound) # 仅播放专用确认音
ButtonAudio.set_sound(button, confirm_sound, down_sound) # 替换两段
ButtonAudio.set_sound(button, null)          # 恢复所属类别的设置，包括留空
ButtonAudio.set_muted(button)                # 静音，保留原有音效配置
ButtonAudio.set_muted(button, false)         # 解除静音
```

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
godot --headless --script res://tests/momentum.gd
godot --headless --script res://tests/porter.gd
godot --headless --script res://tests/deck.gd
godot --headless --script res://tests/music_transitions.gd
godot --headless --script res://tests/training_ui.gd
```

[联机测试](tests/duel.gd) 需要两个进程。在两个终端先后运行以下两条命令。两端都输出 `DUEL_OK` 表示完整对局通过。在两条命令的角色编号后都加上 `leave` 可检查中途退出。

```sh
godot --headless --script res://tests/duel.gd -- 0
godot --headless --script res://tests/duel.gd -- 1
```
