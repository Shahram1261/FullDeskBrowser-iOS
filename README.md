# FullDesk Browser (iOS)

Ein nativer iOS-Browser (**SwiftUI + WKWebView**), der Websites im Desktop-Modus mit festem **1920×1080 (Full HD)** Desktop-Viewport, Desktop-User-Agent, gespooften `screen`-/`navigator`-/`matchMedia`-Werten und **virtuellem Mauszeiger / Trackpad** anzeigt.

## Features

- **Standardauflösung 1920 × 1080 (Full HD)** — umschaltbar auf `1280×720`, `1440×900`, `1920×1080`, `2560×1440`
- **Desktop ↔ Mobil Umschalter** — pro Tab individuell oder global als Standard
- **Plattform-Profile**: **Windows 11** (Chrome), **macOS** (Safari 18 — beste WebKit-Kompatibilität auf iOS), **Linux** (Chrome)
- **Automatische Desktop-Weiterleitung** für bekannte Mobile-Subdomains (`m.youtube.com`, `de.m.wikipedia.org`, `m.orf.at`, `m.derstandard.at`, …)
- **Virtuelle Maus / Trackpad-Modus** mit Live-Hover-Events (`pointermove`/`mousemove`), Links-/Rechtsklick, Scroll-Modus und einstellbarer Empfindlichkeit
- **Multi-Tab-Verwaltung** mit persistenten `WKWebView`-Instanzen und Snapshot-Vorschau
- **Startseite mit Live-Diagnose** (zeigt Viewport, `screen`, `platform`, `maxTouchPoints`, `hover`/`pointer` und User-Agent direkt in Echtzeit)

## So bekommst du die fertige `.ipa`-Datei (kostenlos über GitHub Actions)

Da `.ipa`-Dateien nur auf **macOS mit Xcode** kompiliert werden können, enthält dieses Projekt einen fertigen Workflow in `.github/workflows/build-ipa.yml`:

1. Erstelle ein neues GitHub-Repository (öffentlich oder privat).
2. Lade den gesamten Inhalt von `FullDeskBrowser-iOS/` hoch (inkl. verstecktem Ordner `.github/workflows/build-ipa.yml`!).
3. Öffne auf GitHub den Tab **Actions** → **Build Unsigned iOS IPA** → **Run workflow** (läuft auch automatisch bei jedem Push auf `main`).
4. Nach ca. 2–4 Minuten kannst du unter **Artifacts** die Datei **`FullDeskBrowser-IPA`** herunterladen und entpacken → darin liegt **`FullDeskBrowser.ipa`**.

## Auf dem iPhone installieren (Sideloading)

Die erzeugte `.ipa` ist **unsigniert** und lässt sich mit jedem gängigen Tool signieren & installieren:

- **Sideloadly** (Windows / macOS) mit normaler kostenloser Apple ID
- **AltStore / SideStore** (mit automatischer Verlängerung alle 7 Tage)
- **TrollStore** (auf kompatiblen iOS-Versionen)

## Lokal auf einem Mac öffnen

```bash
brew install xcodegen
xcodegen generate
open FullDeskBrowser.xcodeproj
```

> Hinweis zu iOS: Aus App-Store-/Plattform-Gründen nutzen iOS-Apps außerhalb spezieller EU-Browser-Engine-Berechtigungen `WKWebView` (Apple WebKit). Die App kombiniert `preferredContentMode = .desktop`, Desktop-User-Agent, frühes `WKUserScript` (`@atDocumentStart`) für Viewport-Meta (`width=1920`), `screen`/`navigator`/`matchMedia`-Spoofing und eine virtuelle Maus für bestmögliches Desktop-Verhalten.
