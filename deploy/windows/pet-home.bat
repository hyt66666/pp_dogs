@echo off
rem pp_dogs launcher for Windows. ASCII only on purpose: cmd mis-parses non-ASCII batch files on some code pages.
rem Chinese guide: see README.md
setlocal DisableDelayedExpansion
title pp_dogs
set "PORT=8765"
set "URL=http://127.0.0.1:%PORT%/"
set "RUNKEY=HKCU\Software\Microsoft\Windows\CurrentVersion\Run"
set "PYVER=3.14.11"
set "HERE=%~dp0"
for %%I in ("%~dp0..\..\server.py") do set "SRV=%%~fI"

rem Fallback only: a Python 3 already installed on this PC (py launcher, then PATH, then the default install folder).
set "PY="
set "OPT="
for %%P in (pyw.exe) do if not "%%~$PATH:P"=="" set "PY=%%~$PATH:P"
if defined PY set "OPT=-3"
if not defined PY for %%P in (pythonw.exe) do if not "%%~$PATH:P"=="" set "PY=%%~$PATH:P"
if not defined PY for /d %%D in ("%LocalAppData%\Programs\Python\Python3*") do if exist "%%~D\pythonw.exe" set "PY=%%~D\pythonw.exe"

rem Delayed expansion from here on, so folder names with ( ) or ^& are safe.
setlocal EnableDelayedExpansion
if not exist "!SRV!" goto nosrv

rem Built-in Python: unpack the official embeddable zip next to this file on first run. No install, no network.
set "BDIR=!HERE!python-!PYVER!"
set "BTMP=python-!PYVER!.tmp"
set "BZIP=python-!PYVER!-embed-amd64.zip"
if exist "!BDIR!\pythonw.exe" goto builtin
if not exist "!HERE!!BZIP!" goto picked
if /i "!PROCESSOR_ARCHITECTURE!"=="x86" if not defined PROCESSOR_ARCHITEW6432 goto picked
echo.
echo   First run: unpacking the built-in Python, please wait a few seconds...
pushd "!HERE!"
if errorlevel 1 goto picked
if exist "!BTMP!" rmdir /s /q "!BTMP!"
mkdir "!BTMP!"
"!SystemRoot!\System32\tar.exe" -xf "!BZIP!" -C "!BTMP!" >nul 2>nul
if errorlevel 1 powershell -NoProfile -Command "Expand-Archive -LiteralPath $env:BZIP -DestinationPath $env:BTMP -Force"
if errorlevel 1 goto unpackfail
rem Antivirus may hold the new files for a moment, so try the rename a few times.
for /l %%N in (1,1,8) do if exist "!BTMP!" ren "!BTMP!" "python-!PYVER!" 2>nul || timeout /t 1 /nobreak >nul
:unpackfail
if exist "!BTMP!" rmdir /s /q "!BTMP!"
popd

:builtin
if not exist "!BDIR!\pythonw.exe" goto picked
"!BDIR!\python.exe" -c "import ssl, http.server, urllib.request" >nul 2>nul
if errorlevel 1 goto picked
set "PY=!BDIR!\pythonw.exe"
set "OPT="

:picked
if not defined PY goto nopy

:menu
cls
echo.
echo   pp_dogs
echo   -------------------------------------
echo   1  Start, and open it in the browser
echo   2  Stop
echo   3  Turn ON  auto start at sign-in
echo   4  Turn OFF auto start at sign-in
echo   5  Exit
echo.
echo   Web page : !URL!
echo   Wallpaper: !URL!?wallpaper=1
echo.
choice /c 12345 /n /m "  Press 1-5: "
if errorlevel 5 goto end
if errorlevel 4 goto autooff
if errorlevel 3 goto autoon
if errorlevel 2 goto stop
if errorlevel 1 goto start
goto end

:start
start "" "!PY!" !OPT! "!SRV!" !PORT!
timeout /t 2 /nobreak >nul
start "" "!URL!"
goto done

:stop
powershell -NoProfile -Command "$p=@(Get-NetTCPConnection -LocalPort $env:PORT -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique); if($p.Count -eq 0){'  Not running.'}; foreach($i in $p){$c=Get-CimInstance Win32_Process -Filter ('ProcessId='+$i); if(([string]$c.CommandLine).Contains('server.py')){Stop-Process -Id $i -Force; '  Stopped.'}else{'  Port is used by another program: '+$c.Name}}"
goto done

:autoon
reg add "!RUNKEY!" /v pp_dogs /t REG_SZ /d "\"!PY!\" !OPT! \"!SRV!\" !PORT!" /f >nul
if errorlevel 1 (echo   Failed.) else (echo   Done. It will start by itself at the next sign-in.)
goto done

:autooff
reg delete "!RUNKEY!" /v pp_dogs /f >nul 2>nul
echo   Auto start is off.
goto done

:nosrv
echo   server.py not found. Unzip the whole project first, and keep this file inside deploy\windows.
goto done

:nopy
echo   The built-in Python cannot run here (it needs 64-bit Windows 10 or later).
echo   Install Python 3 from https://www.python.org/downloads/windows/ and run this again.
goto done

:done
echo.
pause
if defined PY if exist "!SRV!" goto menu

:end
endlocal
