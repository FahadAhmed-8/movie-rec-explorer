# =============================================================
# install_snowflake_odbc.ps1
# Downloads and installs the Snowflake ODBC driver (Windows 64-bit).
# Auto-discovers the current MSI filename from Snowflake's repo.
#
# HOW TO RUN (in an elevated PowerShell window):
#   1. Win key, type "PowerShell", right-click, "Run as administrator"
#   2. cd "$env:USERPROFILE\OneDrive\Desktop\Snowflake project"
#   3. Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
#   4. .\scripts\install_snowflake_odbc.ps1
# =============================================================

$ErrorActionPreference = "Stop"

$BaseUrl = "https://sfc-repo.snowflakecomputing.com/odbc/win64/latest"
$IndexUrl = "$BaseUrl/index.html"

Write-Host ""
Write-Host "==============================================="
Write-Host " Snowflake ODBC driver: download + install"
Write-Host "==============================================="
Write-Host ""

# Use TLS 1.2 (older PowerShell defaults can fail on modern HTTPS)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# Step 1: discover the MSI filename from the index page
Write-Host "Discovering latest MSI filename..." -ForegroundColor Cyan
try {
    $indexHtml = (Invoke-WebRequest -Uri $IndexUrl -UseBasicParsing).Content
} catch {
    Write-Host "ERROR: could not fetch index page $IndexUrl" -ForegroundColor Red
    Write-Host $_.Exception.Message
    exit 1
}

$match = [regex]::Match($indexHtml, 'href="(snowflake[^"]*\.msi)"')
if (-not $match.Success) {
    Write-Host "ERROR: no .msi link found in index page." -ForegroundColor Red
    Write-Host "You may need to download manually from:"
    Write-Host "  https://sfc-repo.snowflakecomputing.com/odbc/win64/latest/index.html"
    exit 1
}

$MsiName = $match.Groups[1].Value
$DownloadUrl = "$BaseUrl/$MsiName"
$TempMsi = Join-Path $env:TEMP $MsiName

Write-Host "Found: $MsiName" -ForegroundColor Green
Write-Host "Downloading from: $DownloadUrl"
Write-Host ""

# Step 2: download
try {
    Invoke-WebRequest -Uri $DownloadUrl -OutFile $TempMsi -UseBasicParsing
} catch {
    Write-Host "ERROR: download failed." -ForegroundColor Red
    Write-Host $_.Exception.Message
    exit 1
}

$sizeMB = [math]::Round((Get-Item $TempMsi).Length / 1MB, 1)
Write-Host "Downloaded $sizeMB MB to $TempMsi" -ForegroundColor Green
Write-Host ""
Write-Host "Installing (silent)..." -ForegroundColor Cyan

# Step 3: install
$proc = Start-Process msiexec.exe `
    -ArgumentList "/i `"$TempMsi`" /qn /norestart" `
    -Wait -PassThru

if ($proc.ExitCode -ne 0) {
    Write-Host "ERROR: msiexec returned exit code $($proc.ExitCode)." -ForegroundColor Red
    Write-Host "Try double-clicking the MSI manually:"
    Write-Host "  $TempMsi"
    exit $proc.ExitCode
}

Write-Host ""
Write-Host "==============================================="
Write-Host " Done. Verifying install..."
Write-Host "==============================================="
Write-Host ""

# Step 4: verify driver is registered
$drivers = Get-OdbcDriver -Platform "64-bit" -ErrorAction SilentlyContinue |
           Where-Object { $_.Name -like "*Snowflake*" }

if ($drivers) {
    Write-Host "Snowflake ODBC driver(s) installed:" -ForegroundColor Green
    $drivers | ForEach-Object { Write-Host "  - $($_.Name)" }
} else {
    Write-Host "Driver not yet showing in Get-OdbcDriver." -ForegroundColor Yellow
    Write-Host "Open 'ODBC Data Sources (64-bit)' from the Start menu and check the Drivers tab manually."
}

# Cleanup
Remove-Item $TempMsi -ErrorAction SilentlyContinue
