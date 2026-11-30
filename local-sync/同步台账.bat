@echo off
setlocal
chcp 65001 >nul 2>&1
title Buddy 台账同步

echo ============================================
echo   Buddy 台账  -  同步
echo ============================================
echo.

REM -- 定位 node.exe（优先用 WorkBuddy 自带的那份，再退到 PATH / DSH / 系统安装）--
set "NODE_EXE="
set "WB_NODE=%USERPROFILE%\.workbuddy\binaries\node\versions"

REM 1) WorkBuddy 的 current 指针：有的版本是目录，有的是一个写着版本号的文本文件
if exist "%WB_NODE%\current\node.exe" set "NODE_EXE=%WB_NODE%\current\node.exe"
if not defined NODE_EXE if exist "%WB_NODE%\current" for /f "usebackq delims=" %%V in ("%WB_NODE%\current") do if exist "%WB_NODE%\%%V\node.exe" set "NODE_EXE=%WB_NODE%\%%V\node.exe"

REM 2) versions\ 下版本号最大的那个目录（WorkBuddy 每次升级都会改目录名，不能写死版本号）
if not defined NODE_EXE for /f "delims=" %%V in ('dir /b /o-n /a:d "%WB_NODE%" 2^>nul') do if not defined NODE_EXE if exist "%WB_NODE%\%%V\node.exe" set "NODE_EXE=%WB_NODE%\%%V\node.exe"

REM 3) PATH 里的 node.exe
if not defined NODE_EXE for %%N in (node.exe) do if not "%%~$PATH:N"=="" set "NODE_EXE=%%~$PATH:N"

REM 4) DeepSeek Harness 自带的 node
if not defined NODE_EXE for /f "delims=" %%V in ('dir /b /o-n /a:d "%USERPROFILE%\.dsh\dsh-runtimes" 2^>nul') do if not defined NODE_EXE if exist "%USERPROFILE%\.dsh\dsh-runtimes\%%V\dependencies\node\bin\node.exe" set "NODE_EXE=%USERPROFILE%\.dsh\dsh-runtimes\%%V\dependencies\node\bin\node.exe"

REM 5) 官方安装包（Program Files\nodejs）
if not defined NODE_EXE if exist "%ProgramFiles%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles%\nodejs\node.exe"
if not defined NODE_EXE if exist "%ProgramFiles(x86)%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles(x86)%\nodejs\node.exe"

if not defined NODE_EXE (
  echo [错误] 没找到 node.exe。
  echo.
  echo 请安装 Node.js，或编辑本文件把 NODE_EXE 直接写成完整路径。
  echo.
  pause
  exit /b 1
)

REM -- TLS：本机有 HTTPS 中间人（SteamTools / WorkBuddy 装的那张根证书在 Windows 证书库里）。
REM    Node 默认不认 Windows 证书库，会报 fetch failed / UNABLE_TO_VERIFY_LEAF_SIGNATURE，
REM    所以这里让它改用系统证书库。
if not defined NODE_USE_SYSTEM_CA set "NODE_USE_SYSTEM_CA=1"
if not defined NODE_EXTRA_CA_CERTS if exist "%USERPROFILE%\.workbuddy\system-ca-bundle.pem" set "NODE_EXTRA_CA_CERTS=%USERPROFILE%\.workbuddy\system-ca-bundle.pem"

echo node  : %NODE_EXE%
echo 脚本  : %~dp0sync-ledger.mjs
echo.
echo 正在同步 ...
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
echo [完成] 台账已更新到最新。
echo        窗口 3 秒后自动关闭。
echo        令牌过期会由脚本自动续期（refreshToken 滚动 60 天），无需人工换令牌。
ping -n 4 127.0.0.1 >nul
exit /b 0

:WARN
echo [未完成] 请看上面的具体原因。
echo.
echo 常见原因：
echo   1. 仓库里还没有台账（云端任务一次都没成功过）
echo   2. 仓库是私有的，公开地址拉不到
echo   3. 网络或代理挡住了 raw.githubusercontent.com / api.github.com
echo   4. 只是「余额不刷新」：令牌过期且自动续期失败（台账照样更新，属正常降级），
echo      把新的 token.local.json 放到本文件夹或桌面即可恢复
goto END

:CFG
echo [配置错误] 请先改 local-sync\sync-config.json：
echo   - 把 "repo" 填成 你的用户名/仓库名
echo   - 仓库必须是公开的，本脚本才能拉
goto END

:OTHER
echo [错误] 未预期的退出码 %RC%
goto END

:END
echo.
echo [结束] 按任意键关闭 ...
pause >nul
endlocal
