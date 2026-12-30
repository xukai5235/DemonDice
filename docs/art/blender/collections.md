# 棋盘模型库

本批模型使用 Blender 5.3 制作，运行时由 Godot 导入 GLB。图鉴、骰面和装备徽章沿用二维原画。

| 内容 | Blender 源文件 | 游戏资源 |
| --- | --- | --- |
| 14 只精英及普通怪兽 | monsters/ 下按怪兽 ID 分文件 | assets/models/monsters/ |
| 24 件道具 | props/items.blend | assets/models/props/items.glb |
| 16 个 Buff | props/buffs.blend | assets/models/props/buffs.glb |
| 21 个地形地标 | props/terrain.blend | assets/models/props/terrain.glb |

## 重建

从项目根目录运行以下命令。重建会覆盖对应的 .blend 和 .glb，手工精修前请保留副本。

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/blender/roster.py
blender -b --factory-startup --python-exit-code 1 -P tools/blender/props.py
godot --headless --path . --import
godot --path . --script res://tests/ui/collection.gd --fixed-fps 60
```

怪兽使用 Idle、Move、Attack、Hit 动作，和王牌共用骨架构造、材质及动作导出工具。新增模型以本地高度 2 为旋转中心。地面单位脚底靠近 0，悬浮单位按轮廓居中。

道具、Buff 和地形集合以 Token_ 加资料目录中的 ID 命名。每个物件用单个网格，原点附近制作几何，展示排布使用物件位置。运行时按网格包围盒居中、等比缩放并复用网格。地形区域的连续地表仍由 terrain_patch.gd 生成，Blender 模型负责区域地标。

检查截图位于 artifacts/screenshots/game/collection_*.png。实机场景检查运行 tests/ui/terrain_view.gd。
