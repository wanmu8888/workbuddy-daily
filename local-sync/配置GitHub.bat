@echo off
setlocal
chcp 65001 >nul 2>&1
title Buddy GitHub Setup

REM -- locate node.exe (WorkBuddy bundled first, then PATH / DSH / system) --
set "NODE_EXE="
set "WB_NODE=%USERPROFILE%\.workbuddy\binaries\node\versions"

REM 1) WorkBuddy's "current" pointer: a directory on some installs,
REM    a plain file holding the version string on others.
if exist "%WB_NODE%\current\node.exe" set "NODE_EXE=%WB_NODE%\current\node.exe"
if not defined NODE_EXE if exist "%WB_NODE%\current" for /f "usebackq delims=" %%V in ("%WB_NODE%\current") do if exist "%WB_NODE%\%%V\node.exe" set "NODE_EXE=%WB_NODE%\%%V\node.exe"

REM 2) newest version folder under versions\ (WorkBuddy renames it on update,
REM    so never hardcode a version number)
if not defined NODE_EXE for /f "delims=" %%V in ('dir /b /o-n /a:d "%WB_NODE%" 2^>nul') do if not defined NODE_EXE if exist "%WB_NODE%\%%V\node.exe" set "NODE_EXE=%WB_NODE%\%%V\node.exe"

REM 3) node.exe on PATH
if not defined NODE_EXE for %%N in (node.exe) do if not "%%~$PATH:N"=="" set "NODE_EXE=%%~$PATH:N"

REM 4) node bundled with DeepSeek Harness
if not defined NODE_EXE for /f "delims=" %%V in ('dir /b /o-n /a:d "%USERPROFILE%\.dsh\dsh-runtimes" 2^>nul') do if not defined NODE_EXE if exist "%USERPROFILE%\.dsh\dsh-runtimes\%%V\dependencies\node\bin\node.exe" set "NODE_EXE=%USERPROFILE%\.dsh\dsh-runtimes\%%V\dependencies\node\bin\node.exe"

REM 5) a regular Node.js install
if not defined NODE_EXE if exist "%ProgramFiles%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles%\nodejs\node.exe"
if not defined NODE_EXE if exist "%ProgramFiles(x86)%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles(x86)%\nodejs\node.exe"

if not defined NODE_EXE goto NO_NODE

REM -- TLS: this machine intercepts HTTPS (a SteamTools / WorkBuddy root CA lives in the
REM    Windows store). Node ignores the Windows store by default, which shows up as
REM    "fetch failed / UNABLE_TO_VERIFY_LEAF_SIGNATURE", so point it at the system store.
if not defined NODE_USE_SYSTEM_CA set "NODE_USE_SYSTEM_CA=1"
if not defined NODE_EXTRA_CA_CERTS if exist "%USERPROFILE%\.workbuddy\system-ca-bundle.pem" set "NODE_EXTRA_CA_CERTS=%USERPROFILE%\.workbuddy\system-ca-bundle.pem"

pushd "%~dp0.."
"%NODE_EXE%" "scripts\setup-github.mjs" --interactive
set "RC=%ERRORLEVEL%"
popd

echo.
if "%RC%"=="0" goto DONE
goto FAILED

:DONE
echo [DONE] Setup finished. You can close this window.
goto END

:FAILED
echo [NOT DONE] See messages above. Fix and run this file again.
echo Re-running is safe. Finished steps are skipped automatically.
goto END

:NO_NODE
echo [ERROR] node.exe not found. Please install Node.js first.
goto END

:END
echo.
pause
endlocal
