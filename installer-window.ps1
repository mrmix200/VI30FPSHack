# Mandy Smooth-Lite installer window / Janela do instalador do modo Fluido-Leve do Mandy.
# It only draws the window and runs installer.ps1 (next to it), which does the work and is plain text like this.
# So monta a janela e roda o installer.ps1 (ao lado), que faz o trabalho e e texto puro como este.
param([string]$Capture, [string]$TestOutput, [ValidateSet('', 'en', 'pt')][string]$Lang = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$engine = Join-Path $PSScriptRoot 'installer.ps1'
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$test = [bool]($Capture -or $TestOutput)
$script:pt = if ($Lang) { $Lang -eq 'pt' } else { (Get-UICulture).TwoLetterISOLanguageName -eq 'pt' }
function T($en, $pt) { if ($script:pt) { $pt } else { $en } }
function AppName { T 'Mandy Smooth-Lite' 'Mandy Fluido-Leve' }

# ---- Colours and fonts ---------------------------------------------------------------------
$cBack = [Drawing.Color]::FromArgb(246, 247, 245)
$cText = [Drawing.Color]::FromArgb(27, 36, 32)
$cMuted = [Drawing.Color]::FromArgb(91, 104, 98)
$cGreen = [Drawing.Color]::FromArgb(15, 122, 92)
$cRed = [Drawing.Color]::FromArgb(176, 58, 46)
$cOrange = [Drawing.Color]::FromArgb(164, 88, 11)
$fTitle = New-Object Drawing.Font('Segoe UI Semibold', 20)
$fNormal = New-Object Drawing.Font('Segoe UI', 10)
$fBold = New-Object Drawing.Font('Segoe UI Semibold', 10)
$fBig = New-Object Drawing.Font('Segoe UI Semibold', 13)
$fMono = New-Object Drawing.Font('Consolas', 9)

function New-Ctl($type, $x, $y, $w, $h, $parent) {
    $c = New-Object "Windows.Forms.$type"
    $c.Location = New-Object Drawing.Point($x, $y)
    $c.Size = New-Object Drawing.Size($w, $h)
    $c.Font = $fNormal
    $parent.Controls.Add($c)
    return $c
}

# ---- Window --------------------------------------------------------------------------------
$form = New-Object Windows.Forms.Form
$form.ClientSize = New-Object Drawing.Size(720, 780)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.BackColor = $cBack
$form.ForeColor = $cText
$form.Font = $fNormal

$lTitle = New-Ctl Label 24 16 500 42 $form
$lTitle.Font = $fTitle
$cLang = New-Ctl ComboBox 556 24 140 26 $form
$cLang.DropDownStyle = 'DropDownList'
[void]$cLang.Items.AddRange(@('English', 'Português'))
$lSub = New-Ctl Label 26 60 670 40 $form
$lSub.ForeColor = $cMuted

# 1. Your PC
$g1 = New-Ctl GroupBox 24 108 672 104 $form
$g1.Font = $fBold
$lCard = New-Ctl Label 16 28 640 22 $g1
$lProgs = New-Ctl Label 16 52 640 44 $g1
$lProgs.ForeColor = $cMuted

# 2. Folders
$g2 = New-Ctl GroupBox 24 222 672 168 $form
$g2.Font = $fBold
$lMandyQ = New-Ctl Label 16 28 640 20 $g2
$tMandy = New-Ctl TextBox 16 50 530 26 $g2
$tMandy.Text = 'C:\Mandy'
$bMandy = New-Ctl Button 556 49 100 28 $g2
$lGameQ = New-Ctl Label 16 88 640 20 $g2
$tGame = New-Ctl TextBox 16 110 530 26 $g2
$bGame = New-Ctl Button 556 109 100 28 $g2
$lGame = New-Ctl Label 16 140 640 20 $g2

# 3. Tuning
$g3 = New-Ctl GroupBox 24 400 672 196 $form
$g3.Font = $fBold
$lFpsQ = New-Ctl Label 16 30 150 22 $g3
$nFps = New-Ctl NumericUpDown 170 28 80 26 $g3
$nFps.DecimalPlaces = 1; $nFps.Minimum = 3; $nFps.Maximum = 60; $nFps.Increment = 0.5; $nFps.Value = 11
$lFps = New-Ctl Label 260 30 400 40 $g3
$lFps.ForeColor = $cMuted
$lGenQ = New-Ctl Label 16 72 150 22 $g3
$cGen = New-Ctl ComboBox 170 70 200 26 $g3
$cGen.DropDownStyle = 'DropDownList'
$genValues = @(4, 3, 2, 0)
$kLight = New-Ctl CheckBox 16 106 640 24 $g3
$kLight.Checked = $true
$kUpdate = New-Ctl CheckBox 16 132 640 24 $g3
$lResult = New-Ctl Label 16 162 640 26 $g3
$lResult.Font = $fBig
$lResult.ForeColor = $cGreen

# Buttons, progress and log
$bInstall = New-Ctl Button 24 608 200 38 $form
$bInstall.Font = $fBold
$bInstall.BackColor = $cGreen; $bInstall.ForeColor = [Drawing.Color]::White; $bInstall.FlatStyle = 'Flat'
$bCalibrate = New-Ctl Button 234 608 250 38 $form
$bClose = New-Ctl Button 596 608 100 38 $form
$bar = New-Ctl ProgressBar 24 654 672 10 $form
$bar.Style = 'Marquee'; $bar.Visible = $false
$tLog = New-Ctl TextBox 24 670 672 98 $form
$tLog.Multiline = $true; $tLog.ReadOnly = $true; $tLog.ScrollBars = 'Vertical'; $tLog.Font = $fMono
$tLog.BackColor = [Drawing.Color]::White

$script:info = $null
$script:proc = $null
$script:shortcut = $null

# ---- Texts in the chosen language ----------------------------------------------------------
function Set-Texts {
    $form.Text = (AppName) + (T ' - installer' ' - instalador')
    $lTitle.Text = AppName
    $lSub.Text = T 'Makes GTA VI on Mandy feel much smoother: frame generation, even Reflex pacing, no more slow motion and lighter graphics. Your real frame rate stays the same; the feel does not.' 'Deixa o GTA VI no Mandy muito mais fluido: geração de quadros, Reflex com ritmo uniforme, fim da câmera lenta e gráficos mais leves. O FPS real não muda; a sensação, sim.'
    $g1.Text = T '1. Your PC' '1. Seu PC'
    $g2.Text = T '2. Folders' '2. Pastas'
    $g3.Text = T '3. Tuning' '3. Ajuste'
    $lMandyQ.Text = T 'Where to install Mandy (downloaded from the official repository and built on your PC)' 'Onde instalar o Mandy (baixado do repositório oficial e compilado no seu PC)'
    $lGameQ.Text = T 'Game folder (the one with game_scarlett_master.exe)' 'Pasta do jogo (a que tem o game_scarlett_master.exe)'
    $bMandy.Text = T 'Browse...' 'Procurar...'
    $bGame.Text = T 'Browse...' 'Procurar...'
    $lFpsQ.Text = T 'Your real FPS' 'Seu FPS real'
    $lGenQ.Text = T 'Frame generation' 'Geração de quadros'
    $sel = [math]::Max(0, $cGen.SelectedIndex)
    $cGen.Items.Clear()
    [void]$cGen.Items.AddRange(@('4x (RTX 50)', '3x (RTX 50)', (T '2x (RTX 40 and 50)' '2x (RTX 40 e 50)'), (T 'Off' 'Desligada')))
    $cGen.SelectedIndex = $sel
    $kLight.Text = T 'Lighter game graphics (recommended on 8 GB cards: fewer small stutters)' 'Gráficos do jogo mais leves (recomendado em placas de 8 GB: menos travadinhas)'
    $kUpdate.Text = T 'Update Mandy to the newest version (if it is already installed)' 'Atualizar o Mandy para a versão mais nova (se ele já estiver instalado)'
    $bInstall.Text = T 'Install' 'Instalar'
    $bCalibrate.Text = T 'Recalibrate the shortcut only' 'Só recalibrar o atalho'
    $bClose.Text = T 'Close' 'Fechar'
    Show-Info
    [void](Test-Game)
    Show-Preview
}

# ---- Numbers (the same as installer.ps1, only to show them beforehand) ----------------------
function Show-Preview {
    if ($cGen.SelectedIndex -lt 0) { return }
    $real = [math]::Max(1, [math]::Floor([double]$nFps.Value))
    $gen = $genValues[$cGen.SelectedIndex]
    $ms = 1000 / $real
    $step = 0
    if ($ms -gt 66.7) { foreach ($s in 100, 125, 200, 250) { if ($s -ge $ms * 1.03) { $step = $s; break } }; if (-not $step) { $step = 250 } }
    $parts = @()
    if ($gen -gt 0) { $parts += (T 'LIMIT ' 'LIMITE ') + ($real * $gen); $parts += "~$($real * $gen) " + (T 'frames on screen' 'quadros na tela') }
    $parts += $(if ($step) { (T 'TIME STEP ' 'TEMPO ') + "$step ms" } else { T 'no slow motion' 'sem câmera lenta' })
    $lResult.Text = ($parts -join '   ·   ')
}
function Test-Game {
    $ok = $tGame.Text -and (Test-Path (Join-Path $tGame.Text.Trim().TrimEnd('\') 'game_scarlett_master.exe'))
    if ($ok) { $lGame.Text = (T 'Found: ' 'Encontrado: ') + 'game_scarlett_master.exe'; $lGame.ForeColor = $cGreen }
    elseif ($tGame.Text) { $lGame.Text = T 'game_scarlett_master.exe is not in this folder.' 'Não achei o game_scarlett_master.exe nesta pasta.'; $lGame.ForeColor = $cRed }
    else { $lGame.Text = T 'Choose the game folder.' 'Escolha a pasta do jogo.'; $lGame.ForeColor = $cOrange }
    return [bool]$ok
}
function Write-Log($t) { $tLog.AppendText($t + "`r`n") }

function Show-Info {
    $i = $script:info
    if (-not $i) { $lCard.Text = T 'Checking your PC...' 'Verificando o seu PC...'; $lProgs.Text = ''; return }
    $lCard.Text = (T 'Graphics card: ' 'Placa de vídeo: ') + $i.Card
    $lCard.ForeColor = $cText
    if (-not $i.Nvidia) { $lCard.ForeColor = $cOrange; $lCard.Text += (T '  (made for NVIDIA RTX)' '  (feito para NVIDIA RTX)') }
    $mark = { param($ok, $name) if ($ok) { "$name ✓" } else { "$name ✗" } }
    $lProgs.Text = (T 'Programs: ' 'Programas: ') + ((& $mark $i.Git 'Git'), (& $mark $i.Rust 'Rust'), (& $mark $i.Vc 'Visual Studio C++') -join '    ')
    $lProgs.ForeColor = $cMuted
    if (-not ($i.Git -and $i.Rust -and $i.Vc)) {
        $lProgs.Text += "`r`n" + (T "Anything missing is installed with winget (Windows' official installer), after you confirm." 'O que faltar será instalado pelo winget (oficial do Windows), com a sua confirmação.')
        $lProgs.ForeColor = $cOrange
    }
    $lFps.Text = if ($i.Fps -gt 0) { (T 'Measured in your last Mandy session: ' 'Medido no seu último jogo pelo Mandy: ') + $i.FpsSource }
                 else { T "Temporary value. After playing 5-10 min with the shortcut, click `"Recalibrate the shortcut only`"." "Valor provisório. Depois de jogar 5-10 min pelo atalho, clique em `"Só recalibrar o atalho`"." }
}

function Invoke-Detect {
    $form.Cursor = 'WaitCursor'
    $script:info = $null
    Show-Info
    $form.Refresh()
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File $engine -Detect 2>$null
    $form.Cursor = 'Default'
    $line = $out | Where-Object { $_ -like 'DETECT:*' } | Select-Object -Last 1
    if (-not $line) { $lCard.Text = T 'Could not check your PC.' 'Não consegui verificar o seu PC.'; return }
    $script:info = $line.Substring(7) | ConvertFrom-Json
    $i = $script:info
    if ($i.MandyDir) { $tMandy.Text = $i.MandyDir }
    if ($i.GameDir) { $tGame.Text = $i.GameDir }
    $cGen.SelectedIndex = [array]::IndexOf($genValues, [int]$i.Gen)
    if ($i.Fps -gt 0) { $nFps.Value = [decimal][math]::Min(60.0, [math]::Max(3.0, [double]$i.Fps)) }
    $kLight.Checked = [bool]$i.LightGraphics
    $bCalibrate.Enabled = [bool]$i.Installed
    Show-Info
    [void](Test-Game)
    Show-Preview
}

# ---- Run installer.ps1 and show its progress in the window ----------------------------------
function Q($s) { '"' + ($s -replace '"', '') + '"' }
function Start-Engine([string[]]$arguments, [string]$what) {
    $langArg = if ($script:pt) { 'pt' } else { 'en' }
    $all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Q $engine), '-NoPrompt', '-Lang', $langArg) + $arguments
    $script:outFile = [IO.Path]::GetTempFileName()
    $script:errFile = [IO.Path]::GetTempFileName()
    $script:read = 0
    $script:shortcut = $null
    foreach ($c in @($bInstall, $bCalibrate, $g2, $g3, $cLang)) { $c.Enabled = $false }
    $bar.Visible = $true
    $tLog.Clear()
    Write-Log "$what..."
    $script:proc = Start-Process -FilePath $ps -ArgumentList ($all -join ' ') -RedirectStandardOutput $script:outFile -RedirectStandardError $script:errFile -WindowStyle Hidden -PassThru
    $null = $script:proc.Handle   # without this, Windows PowerShell loses the exit code
    $timer.Start()
}
function Read-NewOutput {
    try {
        $fs = [IO.File]::Open($script:outFile, 'Open', 'Read', 'ReadWrite')
        try {
            if ($fs.Length -gt $script:read) {
                $fs.Position = $script:read
                $buf = New-Object byte[] ($fs.Length - $script:read)
                $n = $fs.Read($buf, 0, $buf.Length)
                $script:read += $n
                $text = [Text.Encoding]::UTF8.GetString($buf, 0, $n)
                foreach ($l in ($text -split "`r?`n")) {
                    if ($l -like 'SHORTCUT:*') { $script:shortcut = $l.Substring(9); continue }
                    if ($l.Trim()) { Write-Log $l.TrimEnd() }
                }
            }
        } finally { $fs.Close() }
    } catch {}
}
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 400
$timer.Add_Tick({
    Read-NewOutput
    if ($script:proc -and $script:proc.HasExited) {
        $timer.Stop()
        Read-NewOutput
        $code = $script:proc.ExitCode
        $err = (Get-Content $script:errFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)
        Remove-Item $script:outFile, $script:errFile -ErrorAction SilentlyContinue
        $bar.Visible = $false
        foreach ($c in @($bInstall, $g2, $g3, $cLang)) { $c.Enabled = $true }
        if ($code -eq 0 -and $script:shortcut) {
            $bCalibrate.Enabled = $true
            Write-Log ''
            Write-Log ((T 'Done! Shortcut: ' 'Pronto! Atalho: ') + $script:shortcut)
            if ($TestOutput) { if ($Capture) { Save-Capture }; $form.Close(); return }
            $msg = T "Done!`r`n`r`nThe shortcut was created:`r`n$($script:shortcut)`r`n`r`nStart the game with it. The first start takes a while (Mandy builds its shaders).`r`nAfter playing 5-10 minutes, open this installer again and click `"Recalibrate the shortcut only`".`r`n`r`nOpen the shortcut's folder now?" "Pronto!`r`n`r`nO atalho foi criado:`r`n$($script:shortcut)`r`n`r`nAbra o jogo por ele. A primeira vez demora (o Mandy monta os shaders).`r`nDepois de jogar 5-10 minutos, abra este instalador de novo e clique em `"Só recalibrar o atalho`".`r`n`r`nAbrir a pasta do atalho agora?"
            $r = [Windows.Forms.MessageBox]::Show($msg, (AppName), 'YesNo', 'Information')
            if ($r -eq 'Yes') { Start-Process explorer.exe "/select,`"$($script:shortcut)`"" }
        } else {
            $bCalibrate.Enabled = [bool]($script:info -and $script:info.Installed)
            $msg = if ($err) { ($err -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -First 4) -join "`r`n" } else { (T 'Exit code ' 'Código ') + $code }
            Write-Log ''
            Write-Log ((T 'Error: ' 'Erro: ') + $msg)
            if ($TestOutput) { if ($Capture) { Save-Capture }; $form.Close(); return }
            [void][Windows.Forms.MessageBox]::Show((T "Something went wrong:`r`n`r`n$msg`r`n`r`nThe full log is at the bottom of the window." "Não deu certo:`r`n`r`n$msg`r`n`r`nO registro completo está na parte de baixo da janela."), (AppName), 'OK', 'Error')
        }
    }
})

function Get-CommonArgs {
    $a = @('-GameDir', (Q $tGame.Text.Trim().TrimEnd('\')), '-Fps', ([double]$nFps.Value).ToString([Globalization.CultureInfo]::InvariantCulture), '-Gen', $genValues[$cGen.SelectedIndex])
    if (-not $kLight.Checked) { $a += '-NoLightGraphics' }
    return $a
}

# ---- Events --------------------------------------------------------------------------------
$cLang.Add_SelectedIndexChanged({ $script:pt = ($cLang.SelectedIndex -eq 1); Set-Texts })
$bMandy.Add_Click({
    $d = New-Object Windows.Forms.FolderBrowserDialog
    $d.Description = T 'Choose where to install Mandy (an empty folder, or where it already is)' 'Escolha onde instalar o Mandy (uma pasta vazia, ou onde ele já está)'
    if (Test-Path $tMandy.Text) { $d.SelectedPath = $tMandy.Text }
    if ($d.ShowDialog() -eq 'OK') { $tMandy.Text = $d.SelectedPath }
})
$bGame.Add_Click({
    $d = New-Object Windows.Forms.FolderBrowserDialog
    $d.Description = T 'Choose the game folder (the one with game_scarlett_master.exe)' 'Escolha a pasta do jogo (a que tem o game_scarlett_master.exe)'
    if (Test-Path $tGame.Text) { $d.SelectedPath = $tGame.Text }
    if ($d.ShowDialog() -eq 'OK') { $tGame.Text = $d.SelectedPath; [void](Test-Game) }
})
$tGame.Add_Leave({ [void](Test-Game) })
$nFps.Add_ValueChanged({ Show-Preview })
$cGen.Add_SelectedIndexChanged({ Show-Preview })
$bClose.Add_Click({ $form.Close() })
$form.Add_FormClosing({ if ($script:proc -and -not $script:proc.HasExited -and -not $test) {
        $r = [Windows.Forms.MessageBox]::Show((T 'The installation is still running. Close and stop it?' 'A instalação ainda está rodando. Fechar e interromper?'), (AppName), 'YesNo', 'Warning')
        if ($r -ne 'Yes') { $_.Cancel = $true } else { try { $script:proc.Kill() } catch {} }
    } })

$bInstall.Add_Click({
    if (-not (Test-Game)) { [void][Windows.Forms.MessageBox]::Show((T 'Choose the game folder (the one with game_scarlett_master.exe).' 'Escolha a pasta do jogo (a que tem o game_scarlett_master.exe).'), (AppName), 'OK', 'Warning'); return }
    $md = $tMandy.Text.Trim().TrimEnd('\')
    if (-not $md) { [void][Windows.Forms.MessageBox]::Show((T 'Choose where to install Mandy.' 'Escolha onde instalar o Mandy.'), (AppName), 'OK', 'Warning'); return }
    $isMandy = Test-Path (Join-Path $md 'scripts\play-d3d12.ps1')
    if (-not $isMandy -and (Test-Path $md) -and (Get-ChildItem $md -Force | Select-Object -First 1)) {
        [void][Windows.Forms.MessageBox]::Show((T "The folder $md already has other files in it. Choose an empty folder (or one that does not exist yet) for Mandy." "A pasta $md já tem outros arquivos. Escolha uma pasta vazia (ou que ainda não existe) para o Mandy."), (AppName), 'OK', 'Warning'); return
    }
    $i = $script:info
    if ($i) {
        $missing = @()
        if (-not $i.Git) { $missing += 'Git' }
        if (-not $i.Rust) { $missing += 'Rust' }
        if (-not $i.Vc) { $missing += 'Visual Studio 2022 Build Tools (C++)' }
        if ($missing) {
            $list = $missing -join ', '
            if (-not $i.Winget) { [void][Windows.Forms.MessageBox]::Show((T "Missing: $list.`r`nwinget is not available on this Windows: install these programs manually and open the installer again." "Faltam: $list.`r`nO winget não está disponível neste Windows: instale esses programas manualmente e abra o instalador de novo."), (AppName), 'OK', 'Warning'); return }
            $r = [Windows.Forms.MessageBox]::Show((T "Missing: $list.`r`n`r`nThe installer will install them with winget (Windows' official installer). This can take a while and Windows may ask for permission.`r`n`r`nGo on?" "Faltam: $list.`r`n`r`nO instalador vai instalar pelo winget (o instalador oficial do Windows). Pode demorar e o Windows pode pedir permissão.`r`n`r`nContinuar?"), (AppName), 'YesNo', 'Question')
            if ($r -ne 'Yes') { return }
        }
    }
    $a = @('-MandyDir', (Q $md)) + (Get-CommonArgs)
    if ($kUpdate.Checked) { $a += '-Update' } else { $a += '-NoUpdate' }
    Start-Engine $a (T 'Installing (downloading and building Mandy takes a few minutes the first time)' 'Instalando (baixar e compilar o Mandy leva alguns minutos na primeira vez)')
})
$bCalibrate.Add_Click({
    if (-not (Test-Game)) { return }
    Invoke-Detect
    $a = @('-Calibrate') + (Get-CommonArgs)
    if ($TestOutput) { $a += @('-Output', (Q $TestOutput)) }
    Start-Engine $a (T 'Recalibrating the shortcut from your real frame rate' 'Recalibrando o atalho pelo seu FPS real')
})

function Save-Capture {
    $form.Refresh()
    $bmp = New-Object Drawing.Bitmap($form.Width, $form.Height)
    $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle(0, 0, $form.Width, $form.Height)))
    $bmp.Save($Capture, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$form.Add_Shown({
    $form.Refresh()
    Invoke-Detect
    if ($TestOutput) { $bCalibrate.PerformClick(); return }
    if ($Capture) { Save-Capture; $form.Close() }
})
$cLang.SelectedIndex = $(if ($script:pt) { 1 } else { 0 })   # also fills every text (Set-Texts)
[void]$form.ShowDialog()
