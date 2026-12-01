@echo off
rem Mandy Smooth-Lite / Fluido-Leve - https://github.com/mrmix200/VI30FPSHack
rem Put this file in the game folder, next to game_scarlett_master.exe.
rem Coloque este arquivo na pasta do jogo, ao lado do game_scarlett_master.exe.
rem
rem ===== EDIT HERE / AJUSTE AQUI =====================================================
rem MANDY  = folder where Mandy is / pasta onde esta o Mandy
rem GEN    = frame generation: 4 (RTX 50) or 2 (RTX 40) / geracao de quadros
rem LIMIT  = your real FPS x GEN (see the README table) / seu FPS real x GEN (tabela)
rem STEP   = 100 / 125 / 200 by your real FPS (README table) / pela tabela do README
rem          Side effect: physics glitches (boats flying, vehicles bouncing). 0 = off (slow motion back).
rem          Efeito colateral: bugs na fisica (barcos voando, carros quicando). 0 = desliga (volta a camera lenta).
set MANDY=C:\Mandy
set GEN=4
set LIMIT=44
set STEP=100
rem ====================================================================================
rem Do NOT change frame generation in the F1 menu while playing. / NAO troque a geracao no F1.
if not exist "%MANDY%\scripts\play-d3d12.ps1" (echo Mandy not found in %MANDY% - edit the MANDY line. / Mandy nao encontrado: ajuste a linha MANDY. & pause & exit /b 1)
if not exist "%~dp0game_scarlett_master.exe" (echo Put this file in the game folder. / Coloque este arquivo na pasta do jogo. & pause & exit /b 1)
echo Mandy Smooth-Lite: frame generation %GEN%x, LIMIT %LIMIT%, STEP %STEP% ms. F3 = FPS panel.
powershell -NoProfile -ExecutionPolicy Bypass -Command "& '%MANDY%\scripts\play-d3d12.ps1' -Game '%~dp0.' -SeriesS -Log -More @{LEONIDA_FRAME_GEN='%GEN%';LEONIDA_FG_LIMIT_FPS='%LIMIT%';LEONIDA_SIM_MAX_STEP_MS='%STEP%';LEONIDA_TITLE_GRAPHICS='performance';LEONIDA_PIPELINE_WAIT_MS='0'}"
if errorlevel 1 pause
