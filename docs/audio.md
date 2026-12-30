# 恶魔骰子 · 音频

由 OpenAI Sound 为本项目生成原创纯音乐与拟音，运行时音频位于 `assets/audio/`，按 [音频目录](../assets/README.md) 分类，均为 48 kHz Ogg Vorbis。源录音保留在本地 `artifacts/sound_originals/`，不随游戏导出。

| 文件 | 使用场景 |
| --- | --- |
| sky.ogg | 主菜单《黑翼悬城》，低音弦乐与远钟，69 秒 |
| menu.ogg | 图鉴与联机房间《古堡藏卷》，暗调拨弦，56.25 秒 |
| atelier.ogg | 怪兽实验室《烬火工坊》，拨奏低音与金属泛音，60.8 秒 |
| deploy.ogg | 出战准备与开局部署《落子之前》，72 秒 |
| board.ogg | 战场《决斗升温》，弦乐、铜管和电吉他配合强劲鼓点，96 秒循环。原始素材降低 3 dB，为投骰和攻击音效留出空间 |
| climax.ogg | 任一核心生命降至 10 或第 35 轮起进入《背水一战》，64 秒 |
| victory.ogg / defeat.ogg | 胜利 16 秒、战败 14 秒，各播放一次。平局用图鉴曲 |
| isles.ogg / arena.ogg | 岛屿风声与竞技场观众，分别循环 32 秒，跟随音效音量 |
| page / step / versus | 翻页、棋子落地、双方阵容切入 |
| ready / enemy | 我方与敌方回合提示 |
| summon / ace / vanish | 实验室装填与精英召唤、王牌登场、退场 |
| parry / shatter | 反击、核心受击 |
| flame / splash / vines / rock / spark | 火、水、木、岩、雷攻击 |
| equip / absorb | 装备道具与吸收增益 |
| slash / bolt / strike | 近战挥击、远程发射与命中 |
| click.ogg | 点击按钮与选择棋子 |
| shake.ogg | 手中实心石骰滚动碰撞 |
| cast.ogg | 前送与松手时的挥动声 |
| impact.ogg | 实心石骰撞击厚木桌或围边的重响 |
| impact_soft.ogg | 石骰弹跳回落的轻响 |
| stone_clack.ogg | 石骰相互碰撞时的短促石质声 |
| unfold.ogg | 骰面逐次翻开、实验室合拢 |
| reveal.ogg | 内容揭晓或实验室装填完成时的晶铃 |

菜单三首配乐在循环接点使用等功率交叉淡变，实测响度分别为 −21.0、−22.4、−22.1 LUFS。[原版菜单配乐](audio/archive/v0_7_4/)不参与导出。音效从分段拟音和单独的挥手录音裁切，调整了增益与尾音。音频管理器位于 `app/game_audio.gd`，由 Godot 自动加载。调整 MUSIC_DB 与 MIX 可分别改变配乐和各音效音量。碰撞声按力度变化，50 毫秒内的重复碰撞合并处理。


首场交锋或第 4 轮进入交战曲，决胜曲一旦启动持续到结算。切换场景时音乐交叉淡变 1.1 秒，环境声 1.5 秒。菜单说明和暂停降低 7 dB，重要事件短时降低 4 dB。比赛倍速不改变配乐速度。召唤声由反向风声与升调晶铃混合，棋子移动和翻页设有触发间隔。

测试命令为 `godot --headless --path . --script res://tests/integration/audio_flow.gd`。
