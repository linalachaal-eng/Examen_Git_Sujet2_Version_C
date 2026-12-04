@echo off
setlocal
title Examen
set "GB="
if exist "%ProgramFiles%\Git\git-bash.exe" set "GB=%ProgramFiles%\Git\git-bash.exe"
if not defined GB if exist "%ProgramFiles(x86)%\Git\git-bash.exe" set "GB=%ProgramFiles(x86)%\Git\git-bash.exe"
if not defined GB if exist "%LocalAppData%\Programs\Git\git-bash.exe" set "GB=%LocalAppData%\Programs\Git\git-bash.exe"
if not defined GB for /f "delims=" %%G in ('where git 2^>nul') do if not defined GB if exist "%%~dpG..\git-bash.exe" set "GB=%%~dpG..\git-bash.exe"
if not defined GB goto absent
if /i "%~1"=="ici" goto ici
start "" "%GB%" --cd="%~dp0." -c "bash demarrer.sh"
exit /b 0
:ici
for %%I in ("%GB%") do set "GD=%%~dpI"
cd /d "%~dp0"
"%GD%bin\bash.exe" --login demarrer.sh
exit /b 0
:absent
echo.
echo  Git Bash est introuvable sur ce poste.
echo  Ouvrez Git Bash dans ce dossier (clic droit, Git Bash Here) et tapez : bash demarrer.sh
echo.
pause
exit /b 1
