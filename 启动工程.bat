@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0" || exit /b 1
set "ENGINE=%GODOT_BIN%"
if defined ENGINE if not exist "%ENGINE%" set "ENGINE="
if not defined ENGINE for %%G in (godot.exe) do set "ENGINE=%%~$PATH:G"
if not defined ENGINE for %%D in (E D C F G) do if not defined ENGINE if exist "%%D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" set "ENGINE=%%D:\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if not defined ENGINE if exist "%ProgramFiles(x86)%\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" set "ENGINE=%ProgramFiles(x86)%\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if not defined ENGINE (
    echo 未找到 Godot 4.8，请将环境变量 GODOT_BIN 设为 Godot 可执行文件的完整路径。
    goto failed
)
set "PROJECT=%CD%"
set "MODE=--editor"
if /i "%~1"=="run" set "MODE="
if /i "%~1"=="prototype" (
    set "PROJECT=%CD%\prototypes\v0_1"
    set "MODE="
)
if not exist "%PROJECT%\project.godot" (
    echo 找不到工程文件 "%PROJECT%\project.godot"
    goto failed
)
if not defined MODE (
    echo 正在检查并导入游戏资源...
    start "" /wait "%ENGINE%" --headless --path "%PROJECT%" --import
    if errorlevel 1 goto failed
)
start "" "%ENGINE%" --path "%PROJECT%" %MODE%
if errorlevel 1 goto failed
popd
exit /b 0

:failed
pause
popd
exit /b 1
