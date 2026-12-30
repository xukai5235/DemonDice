# 测试目录

| 目录 | 内容 |
| --- | --- |
| [unit](unit/) | 地形规则、技能与策略、属性克制组合 |
| [integration](integration/) | 启动、整局、投骰、战斗效果、战术回合、AI 平衡、音频、联机 |
| [ui](ui/) | 说明页边界、选人、地形和伤害数字、主菜单与 HUD 截图、防火墙弹窗 |

从项目根目录运行。基础检查仍使用 `tools/check.ps1`，它会自动定位引擎。若已配置 godot 命令，可单独运行以下示例。

```powershell
godot --headless --path . --script res://tests/integration/smoke.gd
godot --headless --path . --script res://tests/unit/field_rules.gd
godot --headless --path . --script res://tests/ui/rulebook.gd
godot --path . --script res://tests/ui/gothic_view.gd
```

界面截图需要图形模式。截图输出至 artifacts/screenshots/game 和 artifacts/screenshots/rules。联机双端测试参数见[联机说明](../docs/online.md)。
