# 恶魔骰子 · 资源导航

美术和音频放在本目录，规则和数值放在 [content](../content/)，渲染逻辑归入对应功能。

| 要改的内容 | 文件位置 | 使用位置 |
| --- | --- | --- |
| 主菜单与战场背景 | [ui](ui/) | [主菜单](../features/main_menu/main_menu.gd)、[战场装饰](../features/board/table_frame.gd) |
| 怪兽立绘 | [monsters](monsters/) | [怪兽数值](../content/monsters/catalog.gd) |
| 道具、增益 | [items](items/)、[buffs](buffs/) | [图标加载和矢量徽章](../shared/ui/effect_icons.gd) |
| 棋盘、地形和战斗 HUD | [board 模块](../features/board/) | 棋盘、地形、棋座由脚本和着色器生成 |
| 手掌与投骰 | [dice 模块](../features/dice/) | 运行时创建模型 |
| 配乐、环境音 | [music](audio/music/)、[ambience](audio/ambience/) | [音频控制](../app/game_audio.gd) |
| 按键、骰子音效 | [ui](audio/sfx/ui/)、[dice](audio/sfx/dice/) | [声音清单](../docs/audio.md) |
| 攻击与受击、其他战斗事件 | [attack](audio/sfx/attack/)、[battle](audio/sfx/battle/) | 属性与力度在音频控制脚本里选择 |

原始母版见 [docs/art/master](../docs/art/master/)。旧版桌面、浮岛与卡通菜单保留在 [旧菜单归档](../docs/art/archive/menu/)，不随游戏导出。桌面与浮岛插画沿用原项目的 OpenAI ImageGen 素材。测试截图和音频原始文件位于 artifacts，Windows 测试包位于 builds/windows-x86_64/版本号。

替换现有文件时保持文件名和扩展名。移动素材优先使用 Godot 文件系统面板，保留配套 .import 的 UID，并检查使用字符串拼接的路径。
