<#
.SYNOPSIS
    Installs the 2027 Neovim config on native Windows (no WSL needed).

.DESCRIPTION
    1. Updates the repo (fast-forward only), or clones it if this script is not
       inside a checkout. Skipped when the checkout is on a detached HEAD.
    2. Checks prerequisites and reports anything missing.
    3. Backs up the current config folder to <folder>.bak-<timestamp>.
    4. Copies init.lua, lua\ and spell\ from yearly_updates\2027 into the config folder.

    The config folder is taken from Neovim itself (vim.fn.stdpath("config")),
    falling back to %LOCALAPPDATA%\nvim when nvim is not on PATH.

    Files in the config folder that this repo does not carry are kept. -Clean
    replaces the whole folder instead, after a confirmation.

.PARAMETER Clean
    Remove the config folder before installing. Asks first unless -Yes is given.

.PARAMETER NoPull
    Do not update the repo; use the checkout as it is.

.PARAMETER Yes
    Skip the confirmation prompt for -Clean.

.PARAMETER Branch
    Branch to clone when no checkout exists. Default: main.

.PARAMETER WithRustGlancer
    Build and install the rust-glancer binary with cargo, from the pinned
    release tag ($env:RUST_GLANCER_TAG overrides it; default v0.5.3). Needs rustup.

.EXAMPLE
    .\install.ps1
    .\install.ps1 -Clean
#>
[CmdletBinding()]
param(
    [switch]$Clean,
    [switch]$NoPull,
    [switch]$Yes,
    [string]$Branch = 'main',
    [switch]$WithRustGlancer
)

$ErrorActionPreference = 'Stop'
$RepoUrl = 'https://github.com/theodoreOnzGit/neovideConfig.git'

function Write-Warn([string]$Message) { Write-Warning $Message }

# Runs a native command without PowerShell turning its stderr into a terminating error.
function Invoke-Native {
    param([string]$Exe, [string[]]$Arguments)
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = & $Exe @Arguments 2>$null
        return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = $output }
    }
    finally {
        $ErrorActionPreference = $previous
    }
}

function Install-RustGlancer {
    if (Get-Command rust-glancer -ErrorAction SilentlyContinue) {
        Write-Host "rust-glancer already on PATH: $((Get-Command rust-glancer).Source)"
        return
    }
    if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
        throw 'cargo not found. Install Rust with rustup (https://rustup.rs), then re-run with -WithRustGlancer.'
    }
    $tag = if ($env:RUST_GLANCER_TAG) { $env:RUST_GLANCER_TAG } else { 'v0.5.3' }
    $src = Join-Path $env:LOCALAPPDATA 'rust-glancer-src'
    if (Test-Path (Join-Path $src '.git')) {
        git -C $src fetch --depth 1 origin tag $tag
        if ($LASTEXITCODE -ne 0) { throw "git fetch of $tag failed" }
        git -C $src -c advice.detachedHead=false checkout -q $tag
    }
    else {
        git clone --depth 1 --branch $tag 'https://github.com/rust-glancer/rust-glancer' $src
        if ($LASTEXITCODE -ne 0) { throw 'git clone of rust-glancer failed' }
    }

    # Run cargo from inside the checkout so rustup uses the repo's rust-toolchain.toml.
    Write-Host "Building rust-glancer $tag (this takes a few minutes) ..."
    Push-Location $src
    try {
        cargo install --locked --path 'crates\rust-glancer\'
        if ($LASTEXITCODE -ne 0) { throw 'cargo install rust-glancer failed' }
    }
    finally { Pop-Location }

    if (Get-Command rustup -ErrorAction SilentlyContinue) {
        rustup component add rust-src | Out-Null
    }
    if (Get-Command rust-glancer -ErrorAction SilentlyContinue) {
        Write-Host "Installed: $((Get-Command rust-glancer).Source)"
    }
    else {
        Write-Warning 'rust-glancer was built but is not on PATH. Add %USERPROFILE%\.cargo\bin to PATH.'
    }
}

# --- 1. Prerequisites -------------------------------------------------------

$nvimCmd = Get-Command nvim -ErrorAction SilentlyContinue
if (-not $nvimCmd) {
    throw "nvim not found on PATH. Install Neovim 0.11 or newer first: winget install Neovim.Neovim"
}

$versionLine = (Invoke-Native 'nvim' @('--version')).Output | Select-Object -First 1
if ($versionLine -match 'NVIM v(\d+)\.(\d+)') {
    $major = [int]$Matches[1]; $minor = [int]$Matches[2]
    if ($major -eq 0 -and $minor -lt 11) {
        throw "Neovim $($Matches[0]) is too old. This config needs 0.11 or newer."
    }
}
else {
    Write-Warn "could not read the Neovim version from: $versionLine"
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "git not found on PATH. Install it first: winget install -e --id Git.Git"
}

# Config folder, as Neovim reports it.
$configDir = $null
$stdpath = Invoke-Native 'nvim' @('--headless', '-u', 'NONE', '-c', "lua io.write(vim.fn.stdpath('config'))", '-c', 'qa')
if ($stdpath.ExitCode -eq 0 -and $stdpath.Output) {
    $configDir = ($stdpath.Output | Select-Object -Last 1).ToString().Trim()
}
if (-not $configDir) {
    $configDir = Join-Path $env:LOCALAPPDATA 'nvim'
}

if ($WithRustGlancer) { Install-RustGlancer }

# Optional tools: report only, never fail.
if (-not (Get-Command rust-glancer -ErrorAction SilentlyContinue)) {
    Write-Warn 'rust-glancer not found on PATH. Rust LSP will stay off (see README.md, "Install Rust Glancer").'
}
if (Get-Command rustup -ErrorAction SilentlyContinue) {
    $rustSrc = (Invoke-Native 'rustup' @('component', 'list', '--installed')).Output
    if (-not ($rustSrc | Where-Object { $_ -like 'rust-src*' })) {
        Write-Warn 'rust-src is not installed. Run: rustup component add rust-src'
    }
}
else {
    Write-Warn 'rustup not found. Rust tooling needs rustup (see README.md).'
}

# --- 2. Find or fetch the repo ----------------------------------------------

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = $null
$top = Invoke-Native 'git' @('-C', $scriptDir, 'rev-parse', '--show-toplevel')
if ($top.ExitCode -eq 0 -and $top.Output) {
    $repoRoot = ($top.Output | Select-Object -Last 1).ToString().Trim()
}

if ($repoRoot) {
    if ($NoPull) {
        Write-Host "Using checkout as it is: $repoRoot"
    }
    elseif ((Invoke-Native 'git' @('-C', $repoRoot, 'symbolic-ref', '-q', 'HEAD')).ExitCode -eq 0) {
        Write-Host "Pulling $repoRoot ..."
        git -C $repoRoot pull --ff-only
        if ($LASTEXITCODE -ne 0) { throw 'git pull --ff-only failed. Resolve the repo state first.' }
    }
    else {
        Write-Warn "$repoRoot is on a detached HEAD (a submodule, perhaps). Skipping pull."
    }
}
else {
    $repoRoot = Join-Path $env:LOCALAPPDATA 'neovideConfig'
    if ((Test-Path (Join-Path $repoRoot '.git')) -and $NoPull) {
        Write-Host "Using existing clone: $repoRoot"
    }
    elseif (Test-Path (Join-Path $repoRoot '.git')) {
        Write-Host "Pulling $repoRoot ..."
        git -C $repoRoot pull --ff-only
        if ($LASTEXITCODE -ne 0) { throw 'git pull --ff-only failed. Resolve the repo state first.' }
    }
    else {
        Write-Host "Cloning $RepoUrl ($Branch) into $repoRoot ..."
        git clone --branch $Branch $RepoUrl $repoRoot
        if ($LASTEXITCODE -ne 0) { throw 'git clone failed.' }
    }
}

$src = Join-Path $repoRoot 'yearly_updates\2027'
foreach ($item in @('init.lua', 'lua', 'spell')) {
    if (-not (Test-Path (Join-Path $src $item))) {
        throw "$src\$item is missing. Is the branch right? Try -Branch develop."
    }
}

# --- 3. Back up and install -------------------------------------------------

Write-Host "Config folder: $configDir"

if ($Clean) {
    if (Test-Path $configDir) {
        $item = Get-Item $configDir -Force
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "$configDir is a link or junction. Remove it yourself if you want a clean install."
        }
    }
    if ($repoRoot.StartsWith($configDir.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Refusing -Clean: the repo lives inside the config folder.'
    }
    if ((Test-Path $configDir) -and -not $Yes) {
        $answer = Read-Host "Delete $configDir and everything in it? Type 'yes' to continue"
        if ($answer -ne 'yes') { Write-Host 'Aborted; nothing changed.'; exit 1 }
    }
}

if (Test-Path $configDir) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backup = "$configDir.bak-$stamp"
    Copy-Item -Path $configDir -Destination $backup -Recurse -Force
    Write-Host "Backed up $configDir to $backup"
}

if ($Clean -and (Test-Path $configDir)) {
    Remove-Item -Path $configDir -Recurse -Force
}

New-Item -ItemType Directory -Force -Path (Join-Path $configDir 'lua') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $configDir 'spell') | Out-Null
Copy-Item -Path (Join-Path $src 'init.lua') -Destination $configDir -Force
Copy-Item -Path (Join-Path $src 'lua\*') -Destination (Join-Path $configDir 'lua') -Recurse -Force
Copy-Item -Path (Join-Path $src 'spell\*') -Destination (Join-Path $configDir 'spell') -Recurse -Force
Write-Host "Installed 2027 config into $configDir"

Write-Host 'Next: start nvim. lazy.nvim installs the plugins on first launch.'
Write-Host 'Then run :checkhealth and :Lazy.'
