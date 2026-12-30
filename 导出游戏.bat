@echo off
setlocal
chcp 65001 >nul
echo 恶魔骰子  /  Windows x64
echo [1] 调试版 Debug
echo [2] 发布版 Release
echo [3] 退出
choice /c 123 /n /m "选择导出类型 [1/2/3] "
if errorlevel 3 exit /b 0
if errorlevel 2 (set "MODE=release") else (set "MODE=debug")
powershell.exe -NoProfile -File "%~dp0tools\export_windows.ps1" -Mode "%MODE%"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" echo 导出失败，请查看上方提示。
pause
exit /b %RESULT%
