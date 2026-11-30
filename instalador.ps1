# Instalador do modo Fluido-Leve do Mandy (GTA VI de Xbox Series no PC).
#
# O que ele faz, nesta ordem (e so isso):
#   1. Detecta a placa de video e escolhe a geracao de quadros (RTX 50: 4x, RTX 40: 2x).
#   2. Confere se Git, Rust e Visual Studio 2022 Build Tools estao instalados; se faltar algum,
#      oferece instalar pelo winget (o instalador oficial do Windows), so se voce responder "s".
#   3. Baixa o Mandy do repositorio OFICIAL (git clone https://github.com/ProjectLeonida/mandy).
#   4. Roda o script do proprio Mandy que baixa os arquivos do DLSS do GitHub da NVIDIA.
#   5. Compila o Mandy no seu PC (script do proprio Mandy).
#   6. Acha a pasta do jogo (game_scarlett_master.exe).
#   7. Calcula o LIMITE e o TEMPO pelo seu FPS real (pelos logs do Mandy, ou voce digita).
#   8. Cria o atalho Jogar-Mandy-Fluido-Leve.cmd na pasta do jogo.
# Nao baixa nenhum .exe pronto, nao mexe no registro, nao altera arquivos do jogo.
#
# Recalibrar depois de jogar uns minutos:  Instalar-Mandy-Fluido-Leve.cmd -Calibrar
param(
    [string]$MandyDir,
    [string]$GameDir,
    [double]$Fps = 0,
    [int]$Gen = -1,
    [string]$Saida,
    [switch]$Calibrar,
    [switch]$SemGraficosLeves,
    [switch]$SemPerguntas,
    [switch]$NaoAtualizar,
    [switch]$NaoCompilar
)
$ErrorActionPreference = 'Stop'
$cfgDir = Join-Path $env:LOCALAPPDATA 'MandyFluidoLeve'
$cfgFile = Join-Path $cfgDir 'config.json'

function Titulo($t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Ok($t) { Write-Host "   OK  $t" -ForegroundColor Green }
function Aviso($t) { Write-Host "   !!  $t" -ForegroundColor Yellow }
function Info($t) { Write-Host "       $t" }
function Perguntar($q, $padrao) {
    if ($SemPerguntas) { return $padrao }
    $r = Read-Host "   $q [$padrao]"
    if ([string]::IsNullOrWhiteSpace($r)) { return $padrao } else { return $r.Trim().Trim('"') }
}
function Numero($v) {
    $s = "$v".Trim().Replace(',', '.')
    $n = 0.0
    if ([double]::TryParse($s, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$n) -and $n -gt 0) { return $n }
    throw "Numero invalido: '$v'"
}
function SimNao($q, $padrao) { return (Perguntar "$q (s/n)" $padrao) -match '^[sSyY]' }
function Tem($cmd) { return [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }
function AtualizarPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    $cargo = Join-Path $env:USERPROFILE '.cargo\bin'
    if ((Test-Path $cargo) -and ($env:Path -notlike "*$cargo*")) { $env:Path += ";$cargo" }
}
function Rodar([string]$exe, [string[]]$argumentos) {
    # Roda um programa mostrando a saida; o stderr nao vira erro do PowerShell 5.1.
    $ErrorActionPreference = 'Continue'
    & $exe @argumentos 2>&1 | ForEach-Object { Write-Host "       $_" }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    return $code
}

Write-Host ''
Write-Host '  MANDY FLUIDO-LEVE - instalador' -ForegroundColor Cyan
Write-Host '  Geracao de quadros + Reflex com limite + tempo real + graficos leves'
Write-Host '  Usa so o Mandy oficial (ProjectLeonida/mandy), compilado no seu PC.'

# ---- 1. Placa de video ---------------------------------------------------------------------
Titulo 'Placa de video'
$placas = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
$nvidia = $placas | Where-Object { $_ -match 'NVIDIA' } | Select-Object -First 1
if ($nvidia) { Ok $nvidia } else { Aviso ('Nenhuma placa NVIDIA encontrada (' + ($placas -join ', ') + '). Este modo foi feito para NVIDIA RTX.') }
if ($Gen -lt 0) {
    if ($nvidia -match 'RTX\s*50\d\d') { $Gen = 4 }
    elseif ($nvidia -match 'RTX\s*40\d\d') { $Gen = 2 }
    else { $Gen = 0 }
}
if ($Gen -eq 0) { Aviso 'Sem geracao de quadros (precisa de RTX 40 ou 50). O atalho fica so com tempo real e graficos leves.' }
else { Ok "Geracao de quadros: ${Gen}x" }

# ---- Modo calibrar: usa o que foi instalado antes -----------------------------------------
$cfg = $null
if (Test-Path $cfgFile) { try { $cfg = Get-Content $cfgFile -Raw | ConvertFrom-Json } catch { $cfg = $null } }
if ($Calibrar) {
    if (-not $cfg) { throw 'Nada instalado ainda: rode o instalador sem -Calibrar primeiro.' }
    if (-not $MandyDir) { $MandyDir = $cfg.MandyDir }
    if (-not $GameDir) { $GameDir = $cfg.GameDir }
    if (-not $PSBoundParameters.ContainsKey('SemGraficosLeves') -and -not $cfg.GraficosLeves) { $SemGraficosLeves = $true }
}

if (-not $Calibrar) {
    # ---- 2. Programas necessarios ----------------------------------------------------------
    Titulo 'Programas necessarios'
    AtualizarPath
    $winget = Tem 'winget'
    $faltam = @()
    if (Tem 'git') { Ok 'Git' } else { Aviso 'Git nao encontrado'; $faltam += @{ Nome = 'Git'; Id = 'Git.Git'; Extra = @() } }
    if ((Tem 'cargo') -or (Tem 'rustup')) { Ok 'Rust' } else { Aviso 'Rust nao encontrado'; $faltam += @{ Nome = 'Rust (rustup)'; Id = 'Rustlang.Rustup'; Extra = @() } }
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    $vc = $null
    if (Test-Path $vswhere) { $vc = & $vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null | Select-Object -First 1 }
    if ($vc) { Ok "Visual Studio com C++ ($vc)" } else {
        Aviso 'Visual Studio 2022 Build Tools com C++ nao encontrado'
        $faltam += @{ Nome = 'Visual Studio 2022 Build Tools (C++)'; Id = 'Microsoft.VisualStudio.2022.BuildTools'
            Extra = @('--override', '--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended') }
    }
    foreach ($f in $faltam) {
        if (-not $winget) { throw "Falta $($f.Nome) e o winget nao esta disponivel. Instale manualmente e rode o instalador de novo." }
        if (-not (SimNao "Instalar $($f.Nome) pelo winget agora?" 's')) { throw "Falta $($f.Nome). Instale e rode o instalador de novo." }
        $a = @('install', '--id', $f.Id, '-e', '--source', 'winget', '--accept-package-agreements', '--accept-source-agreements') + $f.Extra
        if ((Rodar 'winget' $a) -ne 0) { Aviso "O winget terminou com erro em $($f.Nome); se nao funcionar, instale manualmente." }
        AtualizarPath
    }
    if (-not (Tem 'git')) { throw 'Git ainda nao aparece. Feche esta janela, abra de novo e rode o instalador outra vez.' }

    # ---- 3. Mandy --------------------------------------------------------------------------
    Titulo 'Mandy (repositorio oficial)'
    if (-not $MandyDir) { $MandyDir = if ($cfg -and $cfg.MandyDir) { $cfg.MandyDir } else { 'C:\Mandy' }; $MandyDir = Perguntar 'Pasta do Mandy' $MandyDir }
    $ehMandy = Test-Path (Join-Path $MandyDir 'scripts\play-d3d12.ps1')
    if ($ehMandy) {
        Ok "Mandy ja esta em $MandyDir"
        if (-not $NaoAtualizar -and (SimNao 'Atualizar o Mandy para a versao mais nova?' 'n')) {
            if ((Rodar 'git' @('-C', $MandyDir, 'pull', '--ff-only')) -ne 0) { Aviso 'Nao deu para atualizar (mudancas locais?). Seguindo com a versao atual.' }
        }
    } else {
        if ((Test-Path $MandyDir) -and (Get-ChildItem $MandyDir -Force | Select-Object -First 1)) { throw "A pasta $MandyDir existe e nao esta vazia. Escolha outra." }
        Info "Baixando https://github.com/ProjectLeonida/mandy em $MandyDir ..."
        if ((Rodar 'git' @('clone', 'https://github.com/ProjectLeonida/mandy', $MandyDir)) -ne 0) { throw 'O git clone falhou.' }
        Ok 'Mandy baixado'
    }
    $d3d12 = Join-Path $MandyDir 'd3d12'

    # ---- 4. Arquivos do DLSS ---------------------------------------------------------------
    Titulo 'Arquivos do DLSS (GitHub da NVIDIA, pelo script do proprio Mandy)'
    $sl = Join-Path $d3d12 'nvidia-sdk\Streamline\bin\x64\sl.interposer.dll'
    $dl = Join-Path $d3d12 'nvidia-sdk\DLSS'
    if ((Test-Path $sl) -and (Test-Path $dl)) { Ok 'Ja estao baixados' }
    elseif (-not $nvidia) { Aviso 'Pulado (sem placa NVIDIA)' }
    else {
        if ((Rodar 'powershell' @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $d3d12 'scripts\get-nvidia-sdks.ps1'))) -ne 0) { Aviso 'O download do DLSS falhou; o jogo roda, mas sem DLSS e sem geracao de quadros.' }
        else { Ok 'Baixados' }
    }

    # ---- 5. Compilar -----------------------------------------------------------------------
    Titulo 'Compilando o Mandy no seu PC (alguns minutos na primeira vez)'
    $exe = Join-Path $d3d12 'target\diag\leonida.exe'
    if ($NaoCompilar -and (Test-Path $exe)) { Ok 'Pulado (ja compilado)' }
    else {
        AtualizarPath
        if ((Rodar 'powershell' @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $d3d12 'scripts\build-nvidia.ps1'))) -ne 0 -or -not (Test-Path $exe)) {
            throw 'A compilacao falhou. Confira se o Rust e o Visual Studio Build Tools (C++) estao instalados e rode de novo.'
        }
        Ok "Compilado: $exe"
    }
}
if (-not (Test-Path (Join-Path $MandyDir 'scripts\play-d3d12.ps1'))) { throw "Nao achei o Mandy em $MandyDir" }

# ---- 6. Pasta do jogo -----------------------------------------------------------------------
Titulo 'Pasta do jogo'
function AcharJogo {
    $achados = @()
    foreach ($d in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -ne $null } | ForEach-Object { $_.Root })) {
        foreach ($base in @("${d}XboxGames", "${d}Games\XboxGames", "${d}Games")) {
            if (Test-Path $base) {
                $achados += Get-ChildItem $base -Filter 'game_scarlett_master.exe' -Recurse -Depth 3 -ErrorAction SilentlyContinue | ForEach-Object { $_.DirectoryName }
            }
        }
    }
    return $achados | Select-Object -Unique
}
if (-not $GameDir) {
    if ($cfg -and $cfg.GameDir -and (Test-Path (Join-Path $cfg.GameDir 'game_scarlett_master.exe'))) { $GameDir = $cfg.GameDir }
    else { $GameDir = AcharJogo | Select-Object -First 1 }
    $GameDir = Perguntar 'Pasta que tem o game_scarlett_master.exe' $GameDir
}
$GameDir = $GameDir.TrimEnd('\')
if (-not (Test-Path (Join-Path $GameDir 'game_scarlett_master.exe'))) { throw "Nao achei game_scarlett_master.exe em $GameDir" }
Ok $GameDir

# ---- 7. FPS real ----------------------------------------------------------------------------
Titulo 'Seu FPS real (sem a geracao de quadros)'
function FpsDosLogs {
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
            return [pscustomobject]@{ Fps = $o[[int][math]::Floor(($o.Count - 1) / 2)]; Segundos = $vals.Count; Log = $l.Name; Data = $l.LastWriteTime }
        }
    }
    return $null
}
if ($Fps -le 0) {
    $m = FpsDosLogs
    if ($m) {
        Ok ("Medido no log {0} ({1:dd/MM HH:mm}, {2} medicoes): mediana {3:N1} FPS" -f $m.Log, $m.Data, $m.Segundos, $m.Fps)
        $Fps = Numero (Perguntar 'FPS real a usar' ('{0:0.0}' -f $m.Fps).Replace(',', '.'))
    } else {
        Aviso 'Ainda nao ha log de uma sessao do Mandy com mais de 4 minutos.'
        Info 'Vou usar um valor provisorio. Depois de jogar uns 5-10 minutos pelo atalho, rode:'
        Info '   Instalar-Mandy-Fluido-Leve.cmd -Calibrar'
        $Fps = Numero (Perguntar 'FPS real (se souber; se nao, deixe 11)' '11')
    }
}
$real = [math]::Max(1, [math]::Floor($Fps))

# ---- 8. Calculo e atalho --------------------------------------------------------------------
Titulo 'Calculo'
$limite = if ($Gen -gt 0) { $real * $Gen } else { 0 }
$frameMs = 1000 / $real
$tempo = 0
if ($frameMs -gt 66.7) { foreach ($s in 100, 125, 200, 250) { if ($s -ge $frameMs * 1.03) { $tempo = $s; break } }; if (-not $tempo) { $tempo = 250 } }
$leves = -not $SemGraficosLeves
Info ("FPS real considerado: {0}  (~{1:N0} ms por quadro)" -f $real, $frameMs)
if ($Gen -gt 0) { Info ("Geracao {0}x, LIMITE do Reflex {1}  ({0} x {2})" -f $Gen, $limite, $real) }
if ($tempo) { Info "TEMPO do jogo: $tempo ms (tira a camera lenta abaixo de 15 FPS)" } else { Info 'TEMPO: nao precisa (FPS real de 15 ou mais)' }
Info ('Graficos leves: ' + $(if ($leves) { 'sim' } else { 'nao' }))

$opcoes = @()
if ($Gen -gt 0) { $opcoes += "LEONIDA_FRAME_GEN='$Gen'"; $opcoes += "LEONIDA_FG_LIMIT_FPS='$limite'" }
if ($tempo) { $opcoes += "LEONIDA_SIM_MAX_STEP_MS='$tempo'" }
if ($leves) { $opcoes += "LEONIDA_TITLE_GRAPHICS='performance'" }
$more = if ($opcoes) { ' -More @{' + ($opcoes -join ';') + '}' } else { '' }
$play = Join-Path $MandyDir 'scripts\play-d3d12.ps1'
$q = { param($p) $p -replace "'", "''" }
$cmd = @(
    '@echo off',
    "rem Mandy Fluido-Leve: geracao ${Gen}x, LIMITE $limite, TEMPO $tempo ms, graficos leves: $leves.",
    "rem Feito pelo instalador para FPS real $real. Recalibrar: rode o instalador com -Calibrar.",
    'rem NAO troque a geracao de quadros no F1 durante o jogo (o LIMITE foi calculado para este multiplicador).',
    'echo Iniciando GTA VI pelo Mandy - Fluido-Leve...',
    'echo No jogo: F3 painel de FPS. Deixe esta janela aberta.',
    'echo.',
    ("powershell -NoProfile -ExecutionPolicy Bypass -Command ""& '{0}' -Game '{1}' -SeriesS -Log{2}""" -f (& $q $play), (& $q $GameDir), $more),
    'if errorlevel 1 pause'
) -join "`r`n"
$destino = if ($Saida) { $Saida } else { $GameDir }
New-Item -ItemType Directory -Force $destino | Out-Null
$arquivo = Join-Path $destino 'Jogar-Mandy-Fluido-Leve.cmd'
[IO.File]::WriteAllText($arquivo, $cmd + "`r`n", [Text.Encoding]::ASCII)
New-Item -ItemType Directory -Force $cfgDir | Out-Null
@{ MandyDir = $MandyDir; GameDir = $GameDir; Gen = $Gen; Fps = $real; GraficosLeves = $leves } | ConvertTo-Json | Set-Content $cfgFile -Encoding UTF8

Titulo 'Pronto'
Ok "Atalho criado: $arquivo"
Info 'Abra o jogo por ele. A primeira vez demora: o Mandy monta os shaders (pode ter tela preta no comeco).'
Info 'Julgue a partir da segunda sessao. Se o ritmo travar, rode de novo com -Calibrar.'
Info 'Se o jogo fechar depois da intro: no F1, deixe o upscale em "padrao (game)".'
Write-Host ''
