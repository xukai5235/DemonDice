# 工程约定

## 目录与依赖

| 路径 | 职责 |
| --- | --- |
| app/ | 正式启动场景、模块装配和页面切换。Bootstrap 下的 ScreenHost 承载页面 |
| features/ | 按功能组织场景、控制脚本和模块内部逻辑，详见 [模块边界](../features/README.md) |
| shared/ | ui 放通用控件、图标与主题辅助脚本 |
| content/ | 按稳定 ID 保存怪兽、道具、Buff 和地形的 catalog.gd 数据表，见[数值导航](../content/README.md) |
| assets/ | 运行时美术和音频，见[资源导航](../assets/README.md) |
| docs/ | 阶段计划、设计决策、验收与素材来源 |
| tests/ | [测试目录](../tests/README.md)，按规则、流程、界面分组 |
| tools/ | 开发辅助脚本 |
| artifacts/ | screenshots 放游戏截图，logs 放日志，audio_previews 放试听，sound_originals 放原始录音，archive 保留历史文件。原始录音请单独备份 |
| builds/ | 版本输出目录，独立于日志，详见 [导出说明](export.md) |
| prototypes/ | 独立旧工程，禁止正式代码引用 |

文档、测试、工具、构建产物及原型通过 .gdignore 隔离。候选画面放 docs/art，采用的运行时资源进入 assets。编辑器会忽略名字以点开头的目录占位文件。

依赖方向为 app 装配 features，features 读取 content 并复用 shared。shared 不引用具体页面。内容定义与运行时状态分开，战斗期间的生命值、增益层数和剩余回合保存在对局对象中，避免写回共享 Resource。素材存入 assets 后，通过资源引用接入场景。

## 开发流程

1. 从计划选择当前阶段，记录目标、边界、待决策项和交付文件。
2. 先确认视觉样稿再批量制作。原始设计和采用资源分开，标记来源、授权、尺寸与使用场景。
3. 按功能交付。场景控制器处理输入和显示，规则由独立模型或服务承担，表现层读取结果。图鉴与对战共用稳定的内容 ID。
4. 在 CHANGELOG.md 记录本次改动、影响范围和已知限制。测试由项目负责人执行，收到结论后更新阶段状态。
5. 记录重要决策时写清背景、备选方案、选择及影响。若需求变更，注明受影响阶段。

资源、脚本和场景文件使用 snake_case，节点名使用 PascalCase。优先用 Godot 编辑器移动已被引用的资源，并保留 .uid 与 .import 文件。不得把机器专用路径写进运行时资源。
