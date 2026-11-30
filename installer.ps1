# Mandy Smooth-Lite installer (GTA VI for Xbox Series running on PC through Mandy).
# The window (installer-window.ps1) runs this script behind the scenes; it also works on its own in a terminal.
#
# What it does, in this order (and nothing else):
#   1. Detects your graphics card and picks frame generation (RTX 50: 4x, RTX 40: 2x).
#   2. Checks that Git, Rust and Visual Studio 2022 Build Tools are installed; anything missing is
#      installed with winget (Windows' official package manager), only after you confirm.
#   3. Downloads Mandy from the OFFICIAL repository (git clone https://github.com/ProjectLeonida/mandy).
#   4. Runs Mandy's own script that downloads the DLSS files from NVIDIA's GitHub.
#   5. Builds Mandy on your PC (Mandy's own script).
#   6. Finds the game folder (game_scarlett_master.exe).
#   7. Works out the LIMIT and the TIME STEP from your real frame rate (from Mandy's logs, or you type it).
#   8. Creates the Play-Mandy-Smooth-Lite.cmd shortcut in the game folder.
# It never downloads a prebuilt .exe, never touches the registry and never changes any game file.
#
# Terminal:  Install-Mandy-Smooth-Lite.cmd -Terminal     (installs, asking questions in the terminal)
#            Install-Mandy-Smooth-Lite.cmd -Calibrate    (recalculates the shortcut from your real frame rate)
param(
    [string]$MandyDir,
    [string]$GameDir,
    [double]$Fps = 0,
    [int]$Gen = -1,
    [string]$Output,
    [switch]$Calibrate,
    [switch]$Detect,
    [switch]$Update,
    [switch]$NoLightGraphics,
    [switch]$NoPrompt,
    [switch]$NoUpdate,
    [switch]$NoBuild
)
$ErrorActionPreference = 'Stop'
try { if ([Console]::IsOutputRedirected) { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } } catch {}
$cfgDir = Join-Path $env:LOCALAPPDATA 'MandySmoothLite'
$cfgFile = Join-Path $cfgDir 'config.json'

function Step($t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Ok($t) { Write-Host "   OK  $t" -ForegroundColor Green }
function Warn($t) { Write-Host "   !!  $t" -ForegroundColor Yellow }
function Info($t) { Write-Host "       $t" }
function Ask($q, $default) {
    if ($NoPrompt) { return $default }
    $r = Read-Host "   $q [$default]"
    if ([string]::IsNullOrWhiteSpace($r)) { return $default } else { return $r.Trim().Trim('"') }
}
function Number($v) {
    $s = "$v".Trim().Replace(',', '.')
    $n = 0.0
    if ([double]::TryParse($s, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$n) -and $n -gt 0) { return $n }
    throw "Not a valid number: '$v'"
}
function YesNo($q, $default) { return (Ask "$q (y/n)" $default) -match '^[yYsS]' }
function Has($cmd) { return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function RefreshPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    $cargo = Join-Path $env:USERPROFILE '.cargo\bin'
    if ((Test-Path $cargo) -and ($env:Path -notlike "*$cargo*")) { $env:Path += ";$cargo" }
}
function Run([string]$exe, [string[]]$arguments) {
    # Runs a program showing its output; Windows PowerShell 5.1 must not treat its stderr as errors.
    $ErrorActionPreference = 'Continue'
    & $exe @arguments 2>&1 | ForEach-Object { Write-Host "       $_" }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    return $code
}
function VcPath {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path $vswhere)) { return $null }
    return (& $vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null | Select-Object -First 1)
}
function FindGame {
    $found = @()
    foreach ($d in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -ne $null } | ForEach-Object { $_.Root })) {
        foreach ($base in @("${d}XboxGames", "${d}Games\XboxGames", "${d}Games")) {
            if (Test-Path $base) {
                $found += Get-ChildItem $base -Filter 'game_scarlett_master.exe' -Recurse -Depth 3 -ErrorAction SilentlyContinue | ForEach-Object { $_.DirectoryName }
            }
        }
    }
    return $found | Select-Object -Unique
}
function FpsFromLogs {
    $logs = Join-Path $env:LOCALAPPDATA 'Leonida\logs'
    if (-not (Test-Path $logs)) { return $null }
    $esc = [char]27
    foreach ($l in (Get-ChildItem $logs -Filter 'play-*.log' | Where-Object Length -gt 5MB | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) {
        $t0 = $null; $vals = @()
        Select-String -Path $l.FullName -Pattern ' fps, [0-9.]+ ms/frame' | ForEach-Object {
            $s = $_.Line -replace "$esc\[[0-9;]*m", ''
            if ($s -match '^(\S+)Z') { $t = [datetime]$Matches[1]; if (-not $t0) { $t0 = $t } } else { $t = $t0 }
            if ($t0 -and ($t - $t0).TotalMinutes -lt 3) { return }
            if ($s -match '([0-9.]+) fps, ([0-9.]+) ms/frame') { $vals += [double]$Matches[1] }
        }
        if ($vals.Count -ge 60) {
            $o = @($vals | Sort-Object)
            return [pscustomobject]@{ Fps = $o[[int][math]::Floor(($o.Count - 1) / 2)]; Samples = $vals.Count; Log = $l.Name; Date = $l.LastWriteTime }
        }
    }
    return $null
}

# ---- Graphics card and previous settings ----------------------------------------------------
$cards = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
$nvidia = $cards | Where-Object { $_ -match 'NVIDIA' } | Select-Object -First 1
$cardGen = if ($nvidia -match 'RTX\s*50\d\d') { 4 } elseif ($nvidia -match 'RTX\s*40\d\d') { 2 } else { 0 }
$cfg = $null
if (Test-Path $cfgFile) { try { $cfg = Get-Content $cfgFile -Raw | ConvertFrom-Json } catch { $cfg = $null } }

# ---- Detect mode: only reports what it found (the window uses this) --------------------------
if ($Detect) {
    RefreshPath
    $game = $null
    if ($cfg -and $cfg.GameDir -and (Test-Path (Join-Path $cfg.GameDir 'game_scarlett_master.exe'))) { $game = $cfg.GameDir }
    if (-not $game) { $game = FindGame | Select-Object -First 1 }
    $m = FpsFromLogs
    $res = [ordered]@{
        Card = if ($nvidia) { $nvidia } else { ($cards -join ', ') }
        Nvidia = [bool]$nvidia
        Gen = $cardGen
        Git = (Has 'git')
        Rust = ((Has 'cargo') -or (Has 'rustup'))
        Vc = [bool](VcPath)
        Winget = (Has 'winget')
        MandyDir = if ($cfg -and $cfg.MandyDir) { $cfg.MandyDir } else { 'C:\Mandy' }
        GameDir = $game
        Fps = if ($m) { [math]::Round($m.Fps, 1) } else { 0 }
        FpsSource = if ($m) { '{0} ({1:yyyy-MM-dd HH:mm})' -f $m.Log, $m.Date } else { '' }
        LightGraphics = if ($cfg) { [bool]$cfg.LightGraphics } else { $true }
        Installed = [bool]$cfg
    }
    Write-Output ('DETECT:' + ($res | ConvertTo-Json -Compress))
    return
}

Write-Host ''
Write-Host '  MANDY SMOOTH-LITE - installer' -ForegroundColor Cyan
Write-Host '  Frame generation + Reflex pacing + real-time game speed + lighter graphics'
Write-Host '  Uses only the official Mandy (ProjectLeonida/mandy), built on your PC.'

# ---- 1. Graphics card ----------------------------------------------------------------------
Step 'Graphics card'
if ($nvidia) { Ok $nvidia } else { Warn ('No NVIDIA card found (' + ($cards -join ', ') + '). This mode is made for NVIDIA RTX.') }
if ($Gen -lt 0) { $Gen = $cardGen }
if ($Gen -eq 0) { Warn 'No frame generation (needs an RTX 40 or 50). The shortcut only gets real-time speed and lighter graphics.' }
else { Ok "Frame generation: ${Gen}x" }

if ($Calibrate) {
    if (-not $cfg) { throw 'Nothing installed yet: install first.' }
    if (-not $MandyDir) { $MandyDir = $cfg.MandyDir }
    if (-not $GameDir) { $GameDir = $cfg.GameDir }
    if (-not $PSBoundParameters.ContainsKey('NoLightGraphics') -and -not $cfg.LightGraphics) { $NoLightGraphics = $true }
}

if (-not $Calibrate) {
    # ---- 2. Required programs --------------------------------------------------------------
    Step 'Required programs'
    RefreshPath
    $winget = Has 'winget'
    $missing = @()
    if (Has 'git') { Ok 'Git' } else { Warn 'Git not found'; $missing += @{ Name = 'Git'; Id = 'Git.Git'; Extra = @() } }
    if ((Has 'cargo') -or (Has 'rustup')) { Ok 'Rust' } else { Warn 'Rust not found'; $missing += @{ Name = 'Rust (rustup)'; Id = 'Rustlang.Rustup'; Extra = @() } }
    $vc = VcPath
    if ($vc) { Ok "Visual Studio with C++ ($vc)" } else {
        Warn 'Visual Studio 2022 Build Tools with C++ not found'
        $missing += @{ Name = 'Visual Studio 2022 Build Tools (C++)'; Id = 'Microsoft.VisualStudio.2022.BuildTools'
            Extra = @('--override', '--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended') }
    }
    foreach ($f in $missing) {
        if (-not $winget) { throw "$($f.Name) is missing and winget is not available. Install it manually and run the installer again." }
        if (-not (YesNo "Install $($f.Name) with winget now?" 'y')) { throw "$($f.Name) is missing. Install it and run the installer again." }
        Info "Installing $($f.Name) with winget (this can take a while; Windows may ask for permission)..."
        $a = @('install', '--id', $f.Id, '-e', '--source', 'winget', '--accept-package-agreements', '--accept-source-agreements') + $f.Extra
        if ((Run 'winget' $a) -ne 0) { Warn "winget reported an error for $($f.Name); if the build fails, install it manually." }
        RefreshPath
    }
    if (-not (Has 'git')) { throw 'Git still does not show up. Close the installer, open it again and retry.' }

    # ---- 3. Mandy --------------------------------------------------------------------------
    Step 'Mandy (official repository)'
    if (-not $MandyDir) { $MandyDir = if ($cfg -and $cfg.MandyDir) { $cfg.MandyDir } else { 'C:\Mandy' }; $MandyDir = Ask 'Mandy folder' $MandyDir }
    $isMandy = Test-Path (Join-Path $MandyDir 'scripts\play-d3d12.ps1')
    if ($isMandy) {
        Ok "Mandy is already in $MandyDir"
        if (-not $NoUpdate -and ($Update -or (YesNo 'Update Mandy to the newest version?' 'n'))) {
            Info 'Updating Mandy...'
            if ((Run 'git' @('-C', $MandyDir, 'pull', '--ff-only')) -ne 0) { Warn 'Could not update (local changes?). Going on with the current version.' }
        }
    } else {
        if ((Test-Path $MandyDir) -and (Get-ChildItem $MandyDir -Force | Select-Object -First 1)) { throw "The folder $MandyDir exists and is not empty. Pick another one." }
        Info "Downloading https://github.com/ProjectLeonida/mandy into $MandyDir ..."
        if ((Run 'git' @('clone', 'https://github.com/ProjectLeonida/mandy', $MandyDir)) -ne 0) { throw 'git clone failed.' }
        Ok 'Mandy downloaded'
    }
    $d3d12 = Join-Path $MandyDir 'd3d12'

    # ---- 4. DLSS files ---------------------------------------------------------------------
    Step "DLSS files (NVIDIA's GitHub, through Mandy's own script)"
    $sl = Join-Path $d3d12 'nvidia-sdk\Streamline\bin\x64\sl.interposer.dll'
    $dl = Join-Path $d3d12 'nvidia-sdk\DLSS'
    if ((Test-Path $sl) -and (Test-Path $dl)) { Ok 'Already downloaded' }
    elseif (-not $nvidia) { Warn 'Skipped (no NVIDIA card)' }
    else {
        if ((Run 'powershell' @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $d3d12 'scripts\get-nvidia-sdks.ps1'))) -ne 0) { Warn 'The DLSS download failed; the game runs, but without DLSS and frame generation.' }
        else { Ok 'Downloaded' }
    }

    # ---- 5. Build ----------------------------------------------------------------------------
    Step 'Building Mandy on your PC (a few minutes the first time)'
    $exe = Join-Path $d3d12 'target\diag\leonida.exe'
    if ($NoBuild -and (Test-Path $exe)) { Ok 'Skipped (already built)' }
    else {
        RefreshPath
        if ((Run 'powershell' @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $d3d12 'scripts\build-nvidia.ps1'))) -ne 0 -or -not (Test-Path $exe)) {
            throw 'The build failed. Check that Rust and Visual Studio Build Tools (C++) are installed and try again.'
        }
        Ok "Built: $exe"
    }
}
if (-not (Test-Path (Join-Path $MandyDir 'scripts\play-d3d12.ps1'))) { throw "Mandy not found in $MandyDir" }

# ---- 6. Game folder -------------------------------------------------------------------------
Step 'Game folder'
if (-not $GameDir) {
    if ($cfg -and $cfg.GameDir -and (Test-Path (Join-Path $cfg.GameDir 'game_scarlett_master.exe'))) { $GameDir = $cfg.GameDir }
    else { $GameDir = FindGame | Select-Object -First 1 }
    $GameDir = Ask 'Folder with game_scarlett_master.exe' $GameDir
}
if (-not $GameDir) { throw 'Game folder not found. Give the folder that holds game_scarlett_master.exe.' }
$GameDir = $GameDir.TrimEnd('\')
if (-not (Test-Path (Join-Path $GameDir 'game_scarlett_master.exe'))) { throw "game_scarlett_master.exe not found in $GameDir" }
Ok $GameDir

# ---- 7. Real frame rate ---------------------------------------------------------------------
Step 'Your real frame rate (without frame generation)'
if ($Fps -le 0) {
    $m = FpsFromLogs
    if ($m) {
        Ok ("Measured in log {0} ({1:yyyy-MM-dd HH:mm}, {2} samples): median {3:N1} FPS" -f $m.Log, $m.Date, $m.Samples, $m.Fps)
        $Fps = Number (Ask 'Real FPS to use' ('{0:0.0}' -f $m.Fps).Replace(',', '.'))
    } else {
        Warn 'There is no log yet of a Mandy session longer than 4 minutes.'
        Info 'Using a temporary value. After playing 5-10 minutes with the shortcut, recalibrate.'
        $Fps = Number (Ask 'Real FPS (if you know it; if not, leave 11)' '11')
    }
} else { Ok ("Given: {0:N1} FPS" -f $Fps) }
$real = [math]::Max(1, [math]::Floor($Fps))

# ---- 8. Numbers and shortcut ----------------------------------------------------------------
Step 'Numbers'
$limit = if ($Gen -gt 0) { $real * $Gen } else { 0 }
$frameMs = 1000 / $real
$step = 0
if ($frameMs -gt 66.7) { foreach ($s in 100, 125, 200, 250) { if ($s -ge $frameMs * 1.03) { $step = $s; break } }; if (-not $step) { $step = 250 } }
$light = -not $NoLightGraphics
Info ("Real FPS used: {0}  (~{1:N0} ms per frame)" -f $real, $frameMs)
if ($Gen -gt 0) { Info ("Frame generation {0}x, Reflex LIMIT {1}  ({0} x {2})" -f $Gen, $limit, $real) }
if ($step) { Info "Game TIME STEP: $step ms (removes the slow motion under 15 FPS)" } else { Info 'TIME STEP: not needed (real FPS of 15 or more)' }
Info ('Lighter graphics: ' + $(if ($light) { 'yes' } else { 'no' }))

$opts = @()
if ($Gen -gt 0) { $opts += "LEONIDA_FRAME_GEN='$Gen'"; $opts += "LEONIDA_FG_LIMIT_FPS='$limit'" }
if ($step) { $opts += "LEONIDA_SIM_MAX_STEP_MS='$step'" }
if ($light) { $opts += "LEONIDA_TITLE_GRAPHICS='performance'" }
$more = if ($opts) { ' -More @{' + ($opts -join ';') + '}' } else { '' }
$play = Join-Path $MandyDir 'scripts\play-d3d12.ps1'
$q = { param($p) $p -replace "'", "''" }
$cmd = @(
    '@echo off',
    "rem Mandy Smooth-Lite: frame generation ${Gen}x, LIMIT $limit, TIME STEP $step ms, lighter graphics: $light.",
    "rem Made by the installer for a real frame rate of $real. To recalibrate, open the installer again.",
    'rem Do NOT change frame generation in the F1 menu while playing (the LIMIT is worked out for this multiplier).',
    'echo Starting GTA VI on Mandy - Smooth-Lite...',
    'echo In game: F3 shows the frame rate panel. Keep this window open.',
    'echo.',
    ("powershell -NoProfile -ExecutionPolicy Bypass -Command ""& '{0}' -Game '{1}' -SeriesS -Log{2}""" -f (& $q $play), (& $q $GameDir), $more),
    'if errorlevel 1 pause'
) -join "`r`n"
$dest = if ($Output) { $Output } else { $GameDir }
New-Item -ItemType Directory -Force $dest | Out-Null
$file = Join-Path $dest 'Play-Mandy-Smooth-Lite.cmd'
[IO.File]::WriteAllText($file, $cmd + "`r`n", [Text.Encoding]::ASCII)
New-Item -ItemType Directory -Force $cfgDir | Out-Null
@{ MandyDir = $MandyDir; GameDir = $GameDir; Gen = $Gen; Fps = $real; LightGraphics = $light } | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8

Step 'Done'
Ok "Shortcut created: $file"
Write-Output "SHORTCUT:$file"
Info 'Start the game with it. The first start takes a while: Mandy builds its shaders (the screen may stay black at first).'
Info 'Judge it from the second session on. If the pacing stutters, recalibrate.'
Info 'If the game closes after the intro: in the F1 menu, set the upscaler to "default (game)".'
Write-Host ''
