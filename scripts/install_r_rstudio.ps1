# =============================================================
# install_r_rstudio.ps1
# One-shot installer for R + RStudio on Windows via winget.
#
# HOW TO RUN:
#   1. Press Win key, type "PowerShell", right-click
#      "Windows PowerShell" -> "Run as administrator".
#   2. cd to the project folder, e.g.
#        cd "$env:USERPROFILE\OneDrive\Desktop\Snowflake project"
#   3. If PowerShell blocks scripts, run this once:
#        Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#   4. Then:
#        .\scripts\install_r_rstudio.ps1
# =============================================================

Write-Host ""
Write-Host "==============================================="
Write-Host " Installing R + RStudio via winget..."
Write-Host "==============================================="
Write-Host ""

# Sanity check: winget present
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "ERROR: 'winget' is not installed on this system."  -ForegroundColor Red
    Write-Host "Install 'App Installer' from the Microsoft Store, then re-run." -ForegroundColor Red
    exit 1
}

# 1. Install R
Write-Host "[1/2] Installing R (RProject.R)..." -ForegroundColor Cyan
winget install --id RProject.R --accept-source-agreements --accept-package-agreements --silent
if ($LASTEXITCODE -ne 0) {
    Write-Host "  R install reported a non-zero exit code ($LASTEXITCODE)." -ForegroundColor Yellow
    Write-Host "  This is often fine if R was already installed." -ForegroundColor Yellow
}

# 2. Install RStudio Desktop
Write-Host ""
Write-Host "[2/2] Installing RStudio Desktop (Posit.RStudio)..." -ForegroundColor Cyan
winget install --id Posit.RStudio --accept-source-agreements --accept-package-agreements --silent
if ($LASTEXITCODE -ne 0) {
    Write-Host "  RStudio install reported a non-zero exit code ($LASTEXITCODE)." -ForegroundColor Yellow
    Write-Host "  Often fine if it was already installed." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "==============================================="
Write-Host " Done."
Write-Host "==============================================="
Write-Host ""
Write-Host "To verify:"
Write-Host "  - Open Start menu, type 'RStudio', hit Enter."
Write-Host "  - In the RStudio console (bottom-left pane), type:"
Write-Host "      R.version.string"
Write-Host "    You should see something like 'R version 4.x.x ...'."
Write-Host ""
