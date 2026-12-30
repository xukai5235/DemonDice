# 版本与导出

当前目标为 Windows x86_64，使用 Godot 4.8 和匹配的 Windows 导出模板。预设名称为 Windows Desktop。默认不签名，游戏数据单独存为 PCK。发布版表示使用 Release 模板，内容仍取决于当前开发阶段。

## 按版本导出

双击根目录的「导出游戏.bat」，选择调试版或发布版。也可以在项目根目录用 PowerShell 执行以下任一命令。

```powershell
.\tools\export_windows.ps1 -Mode debug
.\tools\export_windows.ps1 -Mode release
```

脚本从 project.godot 的 application/config/version 读取版本号。变更版本时只需修改该设置，并在 CHANGELOG.md 记录内容。脚本每次新建独立时间目录，以下为路径示例。

```text
builds/
  windows-x86_64/
    0.0.1-dev/
      debug/<年月日-时分秒-毫秒>/恶魔骰子.exe
      debug/<年月日-时分秒-毫秒>/恶魔骰子.pck
      release/<年月日-时分秒-毫秒>/
  manual/
```

调试和发布使用同一正式入口。脚本仅执行导出并检查进程退出码及两个文件是否存在，不启动成品。若失败，请查看终端及 artifacts/logs 下对应的 export 日志。失败目录可能残留部分文件，请勿分发。

## 编辑器手动导出

打开「项目 → 导出」，选择 Windows Desktop，按需勾选调试模式。默认目标是 builds/manual/恶魔骰子.exe，重复使用相同文件名可能覆盖之前的手动产物。若系统限制运行 PowerShell，可使用这个入口。

预设只包含正式启动场景及其依赖。新增通过字符串动态加载的场景或数据时，在导出预设中补选相应资源，或通过正式入口引用的资源目录表纳入依赖。旧原型单独管理。

## 交付记录

交付时记录版本号、构建时间、平台、构建类型和对应变更。保留同一次构建的完整目录。负责人在目标机器确认启动入口、资源完整性及当前阶段功能，再记录验收结论。
