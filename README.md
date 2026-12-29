# YouTube MP3 Downloader

Ein schlankes Windows-Programm mit grafischer Oberfläche, das YouTube-Links
als MP3 herunterlädt – Link einfügen, **Enter** drücken, fertig. Die MP3 landet
direkt im gewählten Ordner. Mehrere Links kommen in eine Warteschlange.

Im Hintergrund kümmern sich die bewährten Open-Source-Tools
[yt-dlp](https://github.com/yt-dlp/yt-dlp) und
[ffmpeg](https://ffmpeg.org/) um Download und Umwandlung. **Python muss nicht
installiert sein** – alle benötigten Tools lädt das Programm beim ersten Start
automatisch in den Unterordner `bin`.

## Starten

**Empfohlen:** Doppelklick auf `Start.bat`. Das führt den PowerShell-Quelltext
direkt aus – nichts zu installieren, und **keine Antivirus-Fehlalarme**.

> ℹ️ **Warum liegt keine `.exe` im Repo?** Aus PowerShell kompilierte
> `.exe`-Dateien (z. B. via ps2exe) lösen bei **Windows Defender** und anderen
> Virenscannern häufig einen **Fehlalarm** aus – diese „Skript-in-.exe"-Technik
> wird auch von Malware genutzt, der Scanner kann es nicht unterscheiden. Der
> Quelltext hier ist transparent einsehbar und läuft über `Start.bat` ohne
> Warnung. Wer trotzdem eine `.exe` möchte, baut sie lokal selbst:

**Optional – eigene `.exe` bauen:** `YouTube-zu-MP3.ps1` mit [ps2exe](https://github.com/MScholtes/PS2EXE)
kompilieren:

```powershell
Install-Module ps2exe -Scope CurrentUser
Invoke-ps2exe .\YouTube-zu-MP3.ps1 .\YouTube-MP3-Downloader.exe -noConsole -STA -title "YouTube MP3 Downloader"
```

> Beim allerersten Start lädt das Programm einmalig **yt-dlp**, **ffmpeg** und
> **deno** (JavaScript-Laufzeit für YouTube) in den `bin`-Ordner herunter –
> das dauert ca. 1–2 Minuten. Danach startet es sofort.

## Funktionen

- 🎨 Aufgeräumtes, modernes Dark-Theme – einfach zu bedienen
- 🎵 YouTube-Link einfügen → **Enter** → MP3 landet direkt im Zielordner
- 📋 Erkennt einen kopierten Link automatisch aus der Zwischenablage – ein Klick genügt
- 🧰 Warteschlange: weitere Links während eines laufenden Downloads nachlegen
- 🎚️ Qualität wählbar: Beste / 320 / 256 / 192 / 128 kbps
- 📀 **Playlists automatisch**: einfach einen Playlist-Link einfügen – alle Titel werden am Stück geladen (Checkbox „Ganze Playlist" erzwingt das auch bei einzelnen Video-Links mit `&list=`)
- 🖼️ Cover (Vorschaubild) und Titel/Metadaten werden in die MP3 eingebettet
- 🔄 Button „yt-dlp aktualisieren", falls YouTube etwas ändert
- 🧩 deno als JS-Laufzeit integriert → zukunftssicher gegenüber YouTube-Änderungen

## Zielordner

Standard ist `Eigene Musik\Radio-Musik`. In der Oberfläche jederzeit änderbar.

## Hinweise

- **Virenscanner-Fehlalarm:** Eine selbst gebaute `.exe` wird von Windows
  Defender u. ä. oft fälschlich beanstandet (siehe oben). Deshalb am besten
  `Start.bat` nutzen. Bei einer eigenen `.exe` ggf. „Weitere Informationen" →
  „Trotzdem ausführen" bzw. eine Ausnahme im Virenscanner setzen.
- **Spotify-Links funktionieren nicht** – Spotify ist DRM-geschützt. Unterstützt
  werden YouTube und die vielen weiteren von yt-dlp abgedeckten Seiten.

## Rechtliches

Dieses Projekt ist nur ein Komfort-Wrapper um yt-dlp und ffmpeg. Lade
ausschließlich Inhalte herunter, an denen du die Rechte hast bzw. deren Nutzung
erlaubt ist. Das Herunterladen urheberrechtlich geschützter Inhalte kann je nach
Inhalt gegen die Nutzungsbedingungen der jeweiligen Plattform verstoßen – die
Verantwortung dafür liegt bei dir.

## Verwendete Tools

| Tool | Lizenz |
|------|--------|
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) | Unlicense |
| [ffmpeg](https://ffmpeg.org/) | GPL |
| [deno](https://deno.com/) | MIT |
