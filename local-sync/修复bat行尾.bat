@echo off
setlocal
chcp 65001 >nul 2>&1
title Repair .bat line endings

echo ============================================
echo   Repair .bat line endings (LF to CRLF)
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
  echo [ERROR] node.exe not found. Install Node.js first.
  pause
  exit /b 1
)

pushd "%~dp0"
"%NODE_EXE%" "%~dp0repair-bat.mjs"
set "RC=%ERRORLEVEL%"
echo.
"%NODE_EXE%" "%~dp0check-bat-eol.mjs"
popd

echo.
if "%RC%"=="0" echo [DONE] Repair finished. Now double-click the sync bat again.
if not "%RC%"=="0" echo [WARN] Repair reported problems, see above.

echo.
echo Press any key to close ...
pause >nul
endlocal
