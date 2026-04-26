# =============================================================
# push_to_github.ps1
# One-shot: install git + gh, init repo, verify no secrets are
# staged, commit, then create + push to a new GitHub repo.
#
# HOW TO RUN (in elevated PowerShell):
#   1. Win key, type "PowerShell", right-click, Run as administrator
#   2. cd "$env:USERPROFILE\OneDrive\Desktop\Snowflake project"
#   3. Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
#   4. .\scripts\push_to_github.ps1
#
# It will pause partway through to make you authenticate with
# GitHub in a browser. That step is interactive.
# =============================================================

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "==============================================="
Write-Host " Push project to GitHub"
Write-Host "==============================================="
Write-Host ""

# ---- 0. Sanity: are we in the project root? ----
if (-not (Test-Path "app.R")) {
    Write-Host "ERROR: this script must be run from the project root." -ForegroundColor Red
    Write-Host "       Expected to find app.R in the current folder."
    exit 1
}

# ---- 1. Clean up any broken .git folder from earlier attempt ----
if (Test-Path ".git") {
    Write-Host "Found existing .git folder. Removing it for a clean init..." -ForegroundColor Yellow
    Remove-Item -Path ".git" -Recurse -Force
}

# ---- 2. Install git if missing ----
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "[1/4] Installing git via winget..." -ForegroundColor Cyan
    winget install --id Git.Git --accept-source-agreements --accept-package-agreements --silent
    # Refresh PATH for this session
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
} else {
    Write-Host "[1/4] git already installed: $(git --version)" -ForegroundColor Green
}

# ---- 3. Install GitHub CLI if missing ----
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Host "[2/4] Installing GitHub CLI (gh) via winget..." -ForegroundColor Cyan
    winget install --id GitHub.cli --accept-source-agreements --accept-package-agreements --silent
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
} else {
    Write-Host "[2/4] gh already installed: $(gh --version | Select-Object -First 1)" -ForegroundColor Green
}

# Re-check both are callable now
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "ERROR: git still not on PATH. Close this PowerShell window and open a NEW one, then re-run." -ForegroundColor Red
    exit 1
}
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Host "ERROR: gh still not on PATH. Close this PowerShell window and open a NEW one, then re-run." -ForegroundColor Red
    exit 1
}

# ---- 4. Configure git identity ----
Write-Host ""
Write-Host "[3/4] Initialising the local repo..." -ForegroundColor Cyan
git init -b main | Out-Null
git config user.name "Fahad Ahmed"
git config user.email "fahadahmed982004@gmail.com"
git add .

# ---- 5. SECRET CHECK: refuse to commit if anything sensitive slipped through ----
Write-Host ""
Write-Host "Verifying no secrets are staged..." -ForegroundColor Cyan

# List staged files (no stderr noise this way)
$ErrorActionPreference = "Continue"
$staged = & git diff --cached --name-only
$ErrorActionPreference = "Stop"

$forbiddenPatterns = @(
    "^\.Renviron$",
    "^\.snowflake/",
    "^data/.*\.csv$",
    "^cache/.*\.rds$"
)
$leaked = @()
foreach ($f in $staged) {
    foreach ($p in $forbiddenPatterns) {
        if ($f -match $p) {
            $leaked += $f
            break
        }
    }
}
if ($leaked.Count -gt 0) {
    Write-Host ""
    Write-Host "ABORT: the following sensitive files would be committed:" -ForegroundColor Red
    $leaked | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    Write-Host "Check your .gitignore. Aborting before any commit." -ForegroundColor Red
    exit 1
}
Write-Host "OK: no secrets in the staging area ($($staged.Count) files staged)." -ForegroundColor Green

# ---- 6. Show what WILL be committed ----
Write-Host ""
Write-Host "Files to be committed:" -ForegroundColor Cyan
git status --short

Write-Host ""
$confirm = Read-Host "Press Enter to commit, or Ctrl+C to abort"

git commit -m "Initial commit: Movie Recommendation Explorer (Snowflake + R + Shiny)" | Out-Null
Write-Host "Commit created." -ForegroundColor Green

# ---- 7. GitHub auth + repo creation ----
Write-Host ""
Write-Host "[4/4] GitHub authentication" -ForegroundColor Cyan
Write-Host "  A browser window will open. Sign in to GitHub and authorise the gh CLI."
Write-Host "  When prompted in this terminal, choose:"
Write-Host "    - GitHub.com"
Write-Host "    - HTTPS"
Write-Host "    - Yes (authenticate Git with your GitHub credentials)"
Write-Host "    - Login with a web browser"
Write-Host ""
Read-Host "Press Enter to start the GitHub login"

gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    gh auth login
} else {
    Write-Host "Already authenticated with gh." -ForegroundColor Green
}

# ---- 8. Create the repo and push ----
Write-Host ""
Write-Host "Creating GitHub repo + pushing..." -ForegroundColor Cyan
$repoName = "movie-rec-explorer"
$visibility = Read-Host "Repo visibility? [private/public] (default: private)"
if ([string]::IsNullOrWhiteSpace($visibility)) { $visibility = "private" }

gh repo create $repoName --source=. --push --$visibility --description "End-to-end Movie Recommendation Explorer: Snowflake + R + recommenderlab + Shiny."

Write-Host ""
Write-Host "==============================================="
Write-Host " Done. Your repo is live."
Write-Host "==============================================="
Write-Host ""
gh repo view --web 2>&1 | Out-Null
Write-Host "Open it in the browser:" -ForegroundColor Green
gh repo view
