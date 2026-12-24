@echo off
setlocal EnableDelayedExpansion

REM Get the script directory
set "SCRIPT_DIR=%~dp0"
cd /d "%SCRIPT_DIR%"

echo ===================================================
echo    SF Srikakulam - Auto Sync ^& Server Launcher
echo ===================================================

echo.
echo [1/5] Pulling latest updates from GitHub...
call git pull --rebase origin main
if %ERRORLEVEL% NEQ 0 (
    echo Warning: Git pull failed or offline. Attempting to continue...
)

echo.
echo [2/5] Checking Backend Server (Port 3000)...
if not exist "backend\node_modules" (
    echo Installing backend dependencies...
    cd backend
    call npm install
    cd ..
)

powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }"
if %ERRORLEVEL% EQU 0 (
    echo Backend server is already running on port 3000.
) else (
    echo Starting Backend Server...
    start "SF Backend (Port 3000)" cmd /k "cd /d "%SCRIPT_DIR%backend" && npm start"
    echo Waiting for Backend Server to be ready...
    powershell -NoProfile -Command "$ready=$false; for($i=0;$i -lt 30;$i++){ if(Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue){ $ready=$true; break }; Start-Sleep -Milliseconds 500 }; if($ready){ exit 0 } else { exit 1 }"
    if !ERRORLEVEL! NEQ 0 (
        echo ERROR: Backend server did not start on port 3000.
        echo Check the "SF Backend (Port 3000)" window for errors.
        pause
        exit /b 1
    )
    echo Backend Server is ready!
)

echo.
echo [3/5] Checking if Tally is open (Port 9000)...
:CHECK_TALLY
powershell -NoProfile -Command "$t = New-Object System.Net.Sockets.TcpClient; try { $ar = $t.BeginConnect('127.0.0.1', 9000, $null, $null); if ($ar.AsyncWaitHandle.WaitOne(2000, $false) -and $t.Connected) { $t.Close(); exit 0 } } catch {}; exit 1"
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo WARNING: Tally is NOT reachable on http://localhost:9000
    echo Please open Tally Prime / ERP 9 and enable Web Server on port 9000.
    echo.
    choice /C RS /N /M "Press [R] to retry Tally check, or [S] to skip sync and start app: "
    if errorlevel 2 (
        echo Skipping automatic Tally sync.
        goto START_FRONTEND
    )
    goto CHECK_TALLY
)
echo Tally is OPEN and reachable on port 9000!

echo.
echo [4/5] Syncing Stock ^& Ledger Data from Tally and pushing to GitHub...
echo       (Please wait, this usually takes 15-60 seconds...)
powershell -NoProfile -Command "$ErrorActionPreference='Stop'; try { $res = Invoke-RestMethod -Uri 'http://localhost:3000/api/updateStockData' -Method Post -ContentType 'application/json' -Body '{}' -TimeoutSec 300; Write-Host ''; if ($res.tallyError) { Write-Host ('WARNING: ' + $res.message) -ForegroundColor Yellow; Write-Host ('Details: ' + $res.tallyError) -ForegroundColor Yellow; exit 2 }; $brandCount = @($res.data | Where-Object { $_.groupName -ne '_META_DATA_' }).Count; Write-Host ('SUCCESS: Stock synced (' + $brandCount + ' brand groups updated).') -ForegroundColor Green; if ($res.ledgerSync -and $res.ledgerSync.success) { Write-Host ('SUCCESS: Ledger synced (' + $res.ledgerSync.groups + ' groups updated).') -ForegroundColor Green } else { Write-Host ('WARNING: Ledger sync issue - ' + $res.ledgerSync.error) -ForegroundColor Yellow }; Write-Host 'Cloud push (GitHub + auto-deploy) is finishing in the SF Backend window.' -ForegroundColor Cyan; exit 0 } catch { Write-Host ('ERROR: Sync failed - ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"

if %ERRORLEVEL% NEQ 0 (
    echo Sync encountered a warning or error. Check the "SF Backend (Port 3000)" window for details.
)

:START_FRONTEND
echo.
echo [5/5] Checking Frontend Dev Server (Port 5173)...
if not exist "frontend\node_modules" (
    echo Installing frontend dependencies...
    cd frontend
    call npm install
    cd ..
)

powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort 5173 -State Listen -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }"
if %ERRORLEVEL% EQU 0 (
    echo Frontend server is already running on port 5173.
) else (
    echo Starting Frontend Dev Server...
    start "SF Frontend" cmd /k "cd /d "%SCRIPT_DIR%frontend" && npm run dev"
)

echo.
echo ===================================================
echo   All done!
echo   - Backend:  http://localhost:3000
echo   - Frontend: http://localhost:5173
echo   - Live Web: https://shree-footwear.github.io/sf
echo   (Leave the Backend window open until Git push completes!)
echo ===================================================
echo.
pause
