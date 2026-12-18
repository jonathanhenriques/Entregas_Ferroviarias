@echo off
setlocal
set "GAME_EXE=%~dp0build\windows\Trilhos do Amanha.exe"
if exist "%GAME_EXE%" (
    start "" "%GAME_EXE%"
    exit /b 0
)
echo O executavel nao foi encontrado em build\windows.
echo Abra project.godot na Godot 4.6 e pressione F5 para jogar.
pause
