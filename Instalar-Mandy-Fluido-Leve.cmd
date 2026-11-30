@echo off
rem Instalador do modo Fluido-Leve do Mandy. Le o instalador.ps1 (ao lado) antes de rodar, se quiser:
rem e texto puro e diz exatamente o que faz.
rem   Instalar-Mandy-Fluido-Leve.cmd             instala e cria o atalho
rem   Instalar-Mandy-Fluido-Leve.cmd -Calibrar   recalcula o atalho pelo seu FPS real (depois de jogar)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0instalador.ps1" %*
echo.
pause
