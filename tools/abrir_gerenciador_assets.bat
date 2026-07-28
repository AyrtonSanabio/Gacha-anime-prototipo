@echo off
rem Lancador de 2 cliques do Gerenciador de Assets (abre a janela, sem console).
cd /d "%~dp0"
set "PYW=%LOCALAPPDATA%\Programs\Python\Python313\pythonw.exe"
if exist "%PYW%" goto run
set "PYW=pythonw"
:run
start "" "%PYW%" "%~dp0asset_manager.py"
