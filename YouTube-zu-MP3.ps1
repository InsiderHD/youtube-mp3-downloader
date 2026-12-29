<#
    YouTube -> MP3 Downloader (Windows, PowerShell + WinForms)
    Link eingeben -> Enter / "Hinzufuegen" -> landet direkt als MP3 im Ordner.
    Mehrere Links nacheinander moeglich (Warteschlange).
    Nutzt yt-dlp.exe und ffmpeg.exe (portable), die beim ersten Start
    automatisch in den Unterordner "bin" geladen werden.
    Start am besten ueber "Start.bat" (Doppelklick).
#>

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ---------------------------------------------------------------- Pfade
# Ordner der Anwendung ermitteln - funktioniert als .ps1 UND als kompilierte .exe
if ($PSScriptRoot) {
    $root = $PSScriptRoot
} elseif ($MyInvocation.MyCommand.Path) {
    $root = Split-Path -Parent $MyInvocation.MyCommand.Path
} else {
    $root = Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
}
$bin    = Join-Path $root 'bin'
$ytdlp  = Join-Path $bin  'yt-dlp.exe'
$ffmpeg = Join-Path $bin  'ffmpeg.exe'
$deno   = Join-Path $bin  'deno.exe'
New-Item -ItemType Directory -Force -Path $bin | Out-Null

# bin in den PATH dieses Prozesses legen, damit yt-dlp deno (JS-Laufzeit)
# automatisch findet und nutzt.
$env:PATH = "$bin;$env:PATH"

$defaultOut = Join-Path ([Environment]::GetFolderPath('MyMusic')) 'Radio-Musik'

# Status/Warteschlange
$script:busy  = $false
$script:queue = New-Object System.Collections.Queue

# ---------------------------------------------------------------- Farben / Stil
$cBg      = [Drawing.Color]::FromArgb(24, 24, 28)
$cHeader  = [Drawing.Color]::FromArgb(32, 32, 40)
$cInput   = [Drawing.Color]::FromArgb(44, 44, 54)
$cText    = [Drawing.Color]::FromArgb(236, 236, 240)
$cSub     = [Drawing.Color]::FromArgb(152, 154, 164)
$cAccent  = [Drawing.Color]::FromArgb(229, 48, 45)
$cAccentH = [Drawing.Color]::FromArgb(242, 72, 68)
$cBtn     = [Drawing.Color]::FromArgb(54, 54, 64)
$cBtnH    = [Drawing.Color]::FromArgb(72, 72, 86)
$cLog     = [Drawing.Color]::FromArgb(16, 16, 20)

function Style-Button($b, $bg, $bgHover, $fg) {
    $b.FlatStyle = 'Flat'
    $b.FlatAppearance.BorderSize = 0
    $b.BackColor = $bg
    $b.ForeColor = $fg
    $b.Cursor = 'Hand'
    $b.Tag = @{ bg = $bg; hover = $bgHover }
    $b.Add_MouseEnter({ $this.BackColor = $this.Tag.hover })
    $b.Add_MouseLeave({ $this.BackColor = $this.Tag.bg })
}

# ---------------------------------------------------------------- Fenster
$form = New-Object Windows.Forms.Form
$form.Text = 'YouTube MP3 Downloader'
$form.Size = New-Object Drawing.Size(694, 660)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object Drawing.Font('Segoe UI', 9.5)
$form.MinimumSize = New-Object Drawing.Size(600, 540)
$form.BackColor = $cBg
$form.ForeColor = $cText

# --- Header mit Vertrauens-Hinweis ---
$header = New-Object Windows.Forms.Panel
$header.Dock = 'Top'
$header.Height = 68
$header.BackColor = $cHeader
$form.Controls.Add($header)

$headAccent = New-Object Windows.Forms.Panel
$headAccent.Dock = 'Bottom'
$headAccent.Height = 3
$headAccent.BackColor = $cAccent
$header.Controls.Add($headAccent)

$lblTitle = New-Object Windows.Forms.Label
$lblTitle.Text = 'YouTube  ->  MP3'
$lblTitle.Font = New-Object Drawing.Font('Segoe UI Semibold', 16, [Drawing.FontStyle]::Bold)
$lblTitle.ForeColor = $cText
$lblTitle.Location = New-Object Drawing.Point(18, 9)
$lblTitle.AutoSize = $true
$header.Controls.Add($lblTitle)

$lblSub = New-Object Windows.Forms.Label
$lblSub.Text = 'Laeuft lokal auf deinem PC  -  Open Source (yt-dlp + ffmpeg)  -  keine Anmeldung, keine Datensammlung'
$lblSub.ForeColor = $cSub
$lblSub.Font = New-Object Drawing.Font('Segoe UI', 8.5)
$lblSub.Location = New-Object Drawing.Point(20, 42)
$lblSub.AutoSize = $true
$header.Controls.Add($lblSub)

# --- 1. Link-Eingabe (prominent) ---
$lblL = New-Object Windows.Forms.Label
$lblL.Text = '1.  YouTube-Link einfuegen'
$lblL.Font = New-Object Drawing.Font('Segoe UI Semibold', 10)
$lblL.ForeColor = $cText
$lblL.Location = New-Object Drawing.Point(20, 84)
$lblL.AutoSize = $true
$form.Controls.Add($lblL)

$txtUrl = New-Object Windows.Forms.TextBox
$txtUrl.Location = New-Object Drawing.Point(20, 110)
$txtUrl.Size = New-Object Drawing.Size(474, 30)
$txtUrl.Font = New-Object Drawing.Font('Segoe UI', 11)
$txtUrl.BackColor = $cInput
$txtUrl.ForeColor = $cText
$txtUrl.BorderStyle = 'FixedSingle'
$txtUrl.Anchor = 'Top,Left,Right'
$form.Controls.Add($txtUrl)

$btnAdd = New-Object Windows.Forms.Button
$btnAdd.Text = 'Herunterladen'
$btnAdd.Location = New-Object Drawing.Point(506, 109)
$btnAdd.Size = New-Object Drawing.Size(150, 33)
$btnAdd.Font = New-Object Drawing.Font('Segoe UI Semibold', 10)
$btnAdd.Anchor = 'Top,Right'
$form.Controls.Add($btnAdd)
Style-Button $btnAdd $cAccent $cAccentH ([Drawing.Color]::White)

$hint = New-Object Windows.Forms.Label
$hint.Text = 'Enter genuegt. Ein Playlist-Link laedt automatisch alle Titel. Weitere Links kannst du nacheinander einwerfen.'
$hint.ForeColor = $cSub
$hint.Location = New-Object Drawing.Point(20, 148)
$hint.Size = New-Object Drawing.Size(636, 18)
$hint.Anchor = 'Top,Left,Right'
$form.Controls.Add($hint)

# --- 2. Optionen ---
$lblQ = New-Object Windows.Forms.Label
$lblQ.Text = 'Qualitaet'
$lblQ.ForeColor = $cSub
$lblQ.Location = New-Object Drawing.Point(20, 184)
$lblQ.AutoSize = $true
$form.Controls.Add($lblQ)

$cmbQ = New-Object Windows.Forms.ComboBox
$cmbQ.DropDownStyle = 'DropDownList'
$cmbQ.FlatStyle = 'Flat'
$cmbQ.BackColor = $cInput
$cmbQ.ForeColor = $cText
$cmbQ.Location = New-Object Drawing.Point(88, 180)
$cmbQ.Size = New-Object Drawing.Size(110, 24)
[void]$cmbQ.Items.AddRange(@('Beste', '320 kbps', '256 kbps', '192 kbps', '128 kbps'))
$cmbQ.SelectedIndex = 1
$form.Controls.Add($cmbQ)

$chkPlaylist = New-Object Windows.Forms.CheckBox
$chkPlaylist.Text = 'Ganze Playlist'
$chkPlaylist.ForeColor = $cText
$chkPlaylist.FlatStyle = 'Flat'
$chkPlaylist.Location = New-Object Drawing.Point(214, 182)
$chkPlaylist.AutoSize = $true
$form.Controls.Add($chkPlaylist)

$chkThumb = New-Object Windows.Forms.CheckBox
$chkThumb.Text = 'Cover + Titel einbetten'
$chkThumb.ForeColor = $cText
$chkThumb.FlatStyle = 'Flat'
$chkThumb.Checked = $true
$chkThumb.Location = New-Object Drawing.Point(326, 182)
$chkThumb.AutoSize = $true
$form.Controls.Add($chkThumb)

$btnUpdate = New-Object Windows.Forms.Button
$btnUpdate.Text = 'yt-dlp aktualisieren'
$btnUpdate.Location = New-Object Drawing.Point(506, 180)
$btnUpdate.Size = New-Object Drawing.Size(150, 27)
$btnUpdate.Anchor = 'Top,Right'
$form.Controls.Add($btnUpdate)
Style-Button $btnUpdate $cBtn $cBtnH $cText

# --- 3. Zielordner ---
$lblO = New-Object Windows.Forms.Label
$lblO.Text = 'Ordner'
$lblO.ForeColor = $cSub
$lblO.Location = New-Object Drawing.Point(20, 222)
$lblO.AutoSize = $true
$form.Controls.Add($lblO)

$txtOut = New-Object Windows.Forms.TextBox
$txtOut.Location = New-Object Drawing.Point(88, 218)
$txtOut.Size = New-Object Drawing.Size(366, 24)
$txtOut.Text = $defaultOut
$txtOut.BackColor = $cInput
$txtOut.ForeColor = $cText
$txtOut.BorderStyle = 'FixedSingle'
$txtOut.Anchor = 'Top,Left,Right'
$form.Controls.Add($txtOut)

$btnBrowse = New-Object Windows.Forms.Button
$btnBrowse.Text = 'Durchsuchen'
$btnBrowse.Location = New-Object Drawing.Point(464, 217)
$btnBrowse.Size = New-Object Drawing.Size(98, 26)
$btnBrowse.Anchor = 'Top,Right'
$form.Controls.Add($btnBrowse)
Style-Button $btnBrowse $cBtn $cBtnH $cText

$btnFolder = New-Object Windows.Forms.Button
$btnFolder.Text = 'Oeffnen'
$btnFolder.Location = New-Object Drawing.Point(568, 217)
$btnFolder.Size = New-Object Drawing.Size(88, 26)
$btnFolder.Anchor = 'Top,Right'
$form.Controls.Add($btnFolder)
Style-Button $btnFolder $cBtn $cBtnH $cText

# --- Status ---
$lblStatus = New-Object Windows.Forms.Label
$lblStatus.Text = 'Bereit.'
$lblStatus.Font = New-Object Drawing.Font('Segoe UI Semibold', 9)
$lblStatus.ForeColor = $cText
$lblStatus.Location = New-Object Drawing.Point(20, 256)
$lblStatus.Size = New-Object Drawing.Size(636, 20)
$lblStatus.Anchor = 'Top,Left,Right'
$form.Controls.Add($lblStatus)

# --- Protokoll / Log ---
$lblLog = New-Object Windows.Forms.Label
$lblLog.Text = 'Protokoll'
$lblLog.ForeColor = $cSub
$lblLog.Location = New-Object Drawing.Point(20, 284)
$lblLog.AutoSize = $true
$form.Controls.Add($lblLog)

$txtLog = New-Object Windows.Forms.TextBox
$txtLog.Multiline = $true
$txtLog.ScrollBars = 'Vertical'
$txtLog.ReadOnly = $true
$txtLog.BackColor = $cLog
$txtLog.ForeColor = [Drawing.Color]::Gainsboro
$txtLog.BorderStyle = 'FixedSingle'
$txtLog.Font = New-Object Drawing.Font('Consolas', 8.5)
$txtLog.Location = New-Object Drawing.Point(20, 304)
$txtLog.Size = New-Object Drawing.Size(636, 302)
$txtLog.Anchor = 'Top,Bottom,Left,Right'
$form.Controls.Add($txtLog)

# ---------------------------------------------------------------- Helfer
function Log($text) { $txtLog.AppendText($text + "`r`n") }
function Set-Status($text) { $lblStatus.Text = $text; [Windows.Forms.Application]::DoEvents() }

function Get-Quality {
    switch ($cmbQ.SelectedItem) {
        'Beste'    { '0' }   '320 kbps' { '320K' }  '256 kbps' { '256K' }
        '192 kbps' { '192K' } '128 kbps' { '128K' }  default    { '0' }
    }
}
function Quote($s) {
    if ($s -match '[\s"]') { '"' + ($s -replace '"', '\"') + '"' } else { $s }
}
function Download-File($url, $dest) { Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing }

function Ensure-Tools {
    if (-not (Test-Path $ytdlp)) {
        Set-Status 'Lade yt-dlp herunter (einmalig)...'
        Log '==> yt-dlp wird heruntergeladen...'
        Download-File 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe' $ytdlp
        Log '    yt-dlp bereit.'
    }
    if (-not (Test-Path $ffmpeg)) {
        Set-Status 'Lade ffmpeg herunter (einmalig, ca. 80 MB)...'
        Log '==> ffmpeg wird heruntergeladen (einen Moment)...'
        $zip = Join-Path $env:TEMP ('ffmpeg_' + [guid]::NewGuid() + '.zip')
        $tmp = Join-Path $env:TEMP ('ff_' + [guid]::NewGuid())
        Download-File 'https://github.com/yt-dlp/FFmpeg-Builds/releases/latest/download/ffmpeg-master-latest-win64-gpl.zip' $zip
        Set-Status 'Entpacke ffmpeg...'
        Expand-Archive -Path $zip -DestinationPath $tmp -Force
        $exe   = Get-ChildItem $tmp -Recurse -Filter 'ffmpeg.exe'  | Select-Object -First 1
        $probe = Get-ChildItem $tmp -Recurse -Filter 'ffprobe.exe' | Select-Object -First 1
        Copy-Item $exe.FullName $ffmpeg -Force
        if ($probe) { Copy-Item $probe.FullName (Join-Path $bin 'ffprobe.exe') -Force }
        Remove-Item $zip -Force -ErrorAction SilentlyContinue
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
        Log '    ffmpeg bereit.'
    }
    if (-not (Test-Path $deno)) {
        Set-Status 'Lade JS-Laufzeit deno herunter (einmalig, ca. 40 MB)...'
        Log '==> deno (JS-Laufzeit fuer YouTube) wird heruntergeladen...'
        $dz = Join-Path $env:TEMP ('deno_' + [guid]::NewGuid() + '.zip')
        $dt = Join-Path $env:TEMP ('dn_' + [guid]::NewGuid())
        Download-File 'https://github.com/denoland/deno/releases/latest/download/deno-x86_64-pc-windows-msvc.zip' $dz
        Expand-Archive -Path $dz -DestinationPath $dt -Force
        Copy-Item (Get-ChildItem $dt -Recurse -Filter 'deno.exe' | Select-Object -First 1).FullName $deno -Force
        Remove-Item $dz -Force -ErrorAction SilentlyContinue
        Remove-Item $dt -Recurse -Force -ErrorAction SilentlyContinue
        Log '    deno bereit.'
    }
}

function Run-YtDlp($argArray, $statusText) {
    $outFile = Join-Path $env:TEMP ('ytout_' + [guid]::NewGuid() + '.txt')
    $errFile = Join-Path $env:TEMP ('yterr_' + [guid]::NewGuid() + '.txt')
    '' | Set-Content $outFile; '' | Set-Content $errFile
    $argLine = ($argArray | ForEach-Object { Quote $_ }) -join ' '
    $proc = Start-Process -FilePath $ytdlp -ArgumentList $argLine -NoNewWindow -PassThru `
                          -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $srOut = [IO.StreamReader]::new([IO.FileStream]::new($outFile, 'Open', 'Read', 'ReadWrite'))
    $srErr = [IO.StreamReader]::new([IO.FileStream]::new($errFile, 'Open', 'Read', 'ReadWrite'))
    try {
        while (-not $proc.HasExited) {
            $c = $srOut.ReadToEnd(); if ($c) { $txtLog.AppendText($c) }
            $e = $srErr.ReadToEnd(); if ($e) { $txtLog.AppendText($e) }
            Set-Status $statusText
            Start-Sleep -Milliseconds 200
            [Windows.Forms.Application]::DoEvents()
        }
        $c = $srOut.ReadToEnd(); if ($c) { $txtLog.AppendText($c) }
        $e = $srErr.ReadToEnd(); if ($e) { $txtLog.AppendText($e) }
    }
    finally {
        $srOut.Close(); $srErr.Close()
        Remove-Item $outFile, $errFile -Force -ErrorAction SilentlyContinue
    }
    return $proc.ExitCode
}

function Download-One($url) {
    $out = $txtOut.Text.Trim()
    if ($out -eq '') { $out = $defaultOut; $txtOut.Text = $out }
    New-Item -ItemType Directory -Force -Path $out | Out-Null

    $a = @(
        '-x', '--audio-format', 'mp3', '--audio-quality', (Get-Quality),
        '--ffmpeg-location', $bin, '--newline', '--no-mtime', '--embed-metadata',
        '-o', (Join-Path $out '%(title)s.%(ext)s')
    )
    if ($chkThumb.Checked) { $a += '--embed-thumbnail' }
    # Playlist-Logik: Ein reiner Playlist-Link (youtube.com/playlist?list=... oder
    # ein Kanal/Mix) wird automatisch komplett geladen. Bei einem einzelnen
    # Video-Link, der zufaellig Teil einer Playlist ist (watch?v=...&list=...),
    # nur den einen Titel - ausser die Checkbox "Ganze Playlist" ist gesetzt.
    $istPlaylistLink = ($url -match '/playlist\?') -or ($url -match '[?&]list=') -and ($url -notmatch '[?&]v=')
    if ($chkPlaylist.Checked -or $istPlaylistLink) {
        $a += '--yes-playlist'
    } else {
        $a += '--no-playlist'
    }
    $a += $url

    Log ''
    Log "==> $url"
    $code = Run-YtDlp $a "Lade & wandle um..."
    if ($code -eq 0) { Log '    [OK] fertig.' } else { Log "    [FEHLER] Code $code." }
    return $code
}

# Arbeitet die Warteschlange ab (ein Download nach dem anderen)
function Process-Queue {
    if ($script:busy) { return }   # laeuft bereits -> neuer Link wartet in der Queue
    $script:busy = $true
    try {
        Ensure-Tools
        while ($script:queue.Count -gt 0) {
            $url = $script:queue.Dequeue()
            Download-One $url | Out-Null
        }
        Set-Status 'Fertig! Alle Downloads abgeschlossen.'
        try { [System.Media.SystemSounds]::Asterisk.Play() } catch {}
    }
    catch {
        Log "FEHLER: $($_.Exception.Message)"
        Set-Status 'Fehler - siehe Log.'
    }
    finally { $script:busy = $false }
}

function Add-Link {
    $url = $txtUrl.Text.Trim()
    if ($url -eq '') { return }
    $script:queue.Enqueue($url)
    $txtUrl.Clear()
    if ($script:busy) {
        Log "   (in Warteschlange: $url)"
        Set-Status "In Warteschlange ($($script:queue.Count) wartend)..."
    }
    Process-Queue
}

# ---------------------------------------------------------------- Aktionen
$btnBrowse.Add_Click({
    $dlg = New-Object Windows.Forms.FolderBrowserDialog
    $dlg.SelectedPath = if (Test-Path $txtOut.Text) { $txtOut.Text } else { [Environment]::GetFolderPath('MyMusic') }
    if ($dlg.ShowDialog() -eq 'OK') { $txtOut.Text = $dlg.SelectedPath }
})
$btnFolder.Add_Click({
    $out = $txtOut.Text
    if (-not (Test-Path $out)) { New-Item -ItemType Directory -Force -Path $out | Out-Null }
    Start-Process explorer.exe $out
})
$btnAdd.Add_Click({ Add-Link })
$btnUpdate.Add_Click({
    if ($script:busy) { return }
    $script:busy = $true
    try {
        Ensure-Tools
        Log ''
        Log '==> Aktualisiere yt-dlp...'
        Run-YtDlp @('-U') 'Aktualisiere yt-dlp...' | Out-Null
        Set-Status 'yt-dlp ist aktuell.'
    }
    catch {
        Log "FEHLER: $($_.Exception.Message)"
        Set-Status 'Fehler - siehe Log.'
    }
    finally { $script:busy = $false }
})
$txtUrl.Add_KeyDown({
    if ($_.KeyCode -eq 'Enter') {
        $_.SuppressKeyPress = $true
        Add-Link
    }
})

# ---------------------------------------------------------------- Start
# Komfort: Liegt beim Start ein YouTube-Link in der Zwischenablage, direkt
# ins Eingabefeld uebernehmen - dann reicht ein Klick auf "Herunterladen".
try {
    $clip = [Windows.Forms.Clipboard]::GetText()
    if ($clip -and ($clip -match 'youtube\.com|youtu\.be')) {
        $txtUrl.Text = $clip.Trim()
        $txtUrl.SelectionStart = $txtUrl.Text.Length
    }
} catch {}
$form.Add_Shown({ $txtUrl.Focus() })
[void]$form.ShowDialog()
