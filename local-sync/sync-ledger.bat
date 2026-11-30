@echo off
setlocal
chcp 65001 >nul 2>&1
title Buddy Ledger Sync

echo ============================================
echo   Buddy Ledger  -  Sync
echo ============================================
echo.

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

if not defined NODE_EXE (
  echo [ERROR] node.exe not found.
  echo.
  echo Install Node.js, or edit this file and hardcode NODE_EXE.
  echo.
  pause
  exit /b 1
)

REM -- TLS: this machine intercepts HTTPS (a SteamTools / WorkBuddy root CA lives in the
REM    Windows store). Node ignores the Windows store by default, which shows up as
REM    "fetch failed / UNABLE_TO_VERIFY_LEAF_SIGNATURE", so point it at the system store.
if not defined NODE_USE_SYSTEM_CA set "NODE_USE_SYSTEM_CA=1"
if not defined NODE_EXTRA_CA_CERTS if exist "%USERPROFILE%\.workbuddy\system-ca-bundle.pem" set "NODE_EXTRA_CA_CERTS=%USERPROFILE%\.workbuddy\system-ca-bundle.pem"

echo node  : %NODE_EXE%
echo script: %~dp0sync-ledger.mjs
echo.
echo Syncing ...
echo.

pushd "%~dp0"
"%NODE_EXE%" "%~dp0sync-ledger.mjs"
set "RC=%ERRORLEVEL%"
popd

echo.
if "%RC%"=="0" goto OK
if "%RC%"=="2" goto WARN
if "%RC%"=="1" goto CFG
goto OTHER

:OK
echo [DONE] Ledger updated.
echo        Location: %USERPROFILE%\Desktop\Buddy Ledger\
goto END

:WARN
echo [NOT DONE] See messages above.
echo.
echo Common causes:
echo   1. the repo has no ledger yet ^(the workflow never succeeded^)
echo   2. the repo is private, so the raw URL cannot be fetched
echo   3. network / proxy blocked raw.githubusercontent.com
goto END

:CFG
echo [CONFIG ERROR] Please fix sync-config.json first:
echo   - set "repo" to  your-name/your-repo
echo   - the repo must be PUBLIC for this script
goto END

:OTHER
echo [ERROR] unexpected exit code %RC%
goto END

:END
echo.
echo Press any key to close ...
pause >nul
endlocal
