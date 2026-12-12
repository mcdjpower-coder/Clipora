# Clipora

Kostenloser, werbefreier Video-Downloader für Android und iPhone. Die Web-App öffnet direkte MP4-, MOV- und WebM-Links auf iPhone und PC.

[Clipora öffnen](https://mcdjpower-coder.github.io/Clipora/) · [Versionen](https://github.com/mcdjpower-coder/Clipora/releases) · [Fehler melden](https://github.com/mcdjpower-coder/Clipora/issues)

## Android ab 7.0

1. Die signierte Clipora.apk aus den Releases installieren. Unterstützte Architekturen sind arm64-v8a, armeabi-v7a und x86_64.
2. Einen HTTPS-Link teilen oder in Clipora einfügen. MP4 oder MP3 auswählen und den Download starten.
3. App geöffnet lassen. Videos erscheinen in Movies/Clipora, Ton in Music/Clipora. Für die Verarbeitung wird zusätzlicher freier Speicher benötigt.

Beta. Nicht jeder Link funktioniert. Anmeldung, DRM und Livestreams werden nicht unterstützt. Nutze nur eigene oder freigegebene Inhalte und beachte die Bedingungen der jeweiligen Plattform. Keine Clipora-Cloud, keine Konten, keine Werbe-SDKs. Die App verbindet sich direkt mit Inhaltsanbietern.

## iPhone · native Beta

[Installation mit AltStore Classic](https://mcdjpower-coder.github.io/Clipora/#iphone) · [IPA für die eigene Signierung](https://github.com/mcdjpower-coder/Clipora/releases/download/ios-v1.0.0-beta.1/Clipora.ipa)

Die iPhone-App verarbeitet direkte MP4- und MOV-Links sowie einfache HTML-Videoquellen, exportiert auf Wunsch M4A und speichert in „Dateien“ unter „Auf meinem iPhone“ → „Clipora“. Für Fotos das Teilen-Menü nutzen. Bei einem kostenlosen Apple-Konto ist die Signatur sieben Tage gültig. Für AltStore Classic wird ein Computer benötigt. Die Browser-Version bleibt unabhängig davon verfügbar.

Die Plattformunterstützung für YouTube und TikTok ist experimentell. [YouTubeKit](https://github.com/alexeichhorn/YouTubeKit/tree/7618e15c0fe10c8b0aff86b7241cd90cbe447f35) läuft mit lokaler Extraktion. Die [MIT-Lizenz](ios/App/YouTubeKit-LICENSE.txt) liegt in der App. TikTok-Links benötigen eine explizite Freigabe und eine Downloadadresse in den Seitendaten. Die App unterstützt keine Anmeldung oder DRM-Inhalte.

Für den Build auf macOS Xcode und XcodeGen installieren, in `ios` den Befehl `xcodegen generate` ausführen und das Projekt in Xcode öffnen. Mindestziel iOS 13. Details zu Paket und Simulatortest stehen im [iPhone-Workflow](.github/workflows/ios.yml).

## Android-Entwicklung

Java 21, Android SDK 35, Gradle 8.11.1. Die [Build-Anleitung als Workflow](.github/workflows/build.yml) enthält Download und SHA-256-Prüfung der eingebetteten yt-dlp-Version. Vor dem lokalen Build denselben Schritt ausführen und danach `gradle assembleDebug` verwenden. Die Veröffentlichung erfolgt nach separater Signierung. Die Website liegt unter docs. Der Emulator-Test in smoke.sh lädt das mit FFmpeg erzeugte Clipora-Beispiel und vergleicht es byteweise.

## Lizenzen

Clipora steht unter [GPLv3](LICENSE). Abhängigkeiten und zugehörige Quellen umfassen [youtubedl-android und FFmpeg-Build](https://github.com/yausername/youtubedl-android), [yt-dlp](https://github.com/yt-dlp/yt-dlp/tree/2026.12.06), [FFmpeg](https://ffmpeg.org/download.html), [Python](https://www.python.org/downloads/source/), [QuickJS](https://bellard.org/quickjs/) und [AndroidX](https://github.com/androidx/androidx). Es gelten die jeweiligen Lizenzen.

## Freiwillige Unterstützung

[Clipora bei StreamElements unterstützen](https://streamelements.com/crankberlintv/tip). Eine Spende schaltet keine zusätzlichen Funktionen frei.
