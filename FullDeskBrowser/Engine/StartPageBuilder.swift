import Foundation

enum StartPageBuilder {
    static func html(for config: TabConfig) -> String {
        let modeLabel = config.desktopMode
            ? "Desktop aktiv · \(config.resolution.label) · \(config.platform.label)"
            : "Mobiler Modus aktiv"
        let modeColor = config.desktopMode ? "#38bdf8" : "#fbbf24"
        let viewportTag = config.desktopMode
            ? "<meta name=\"viewport\" content=\"width=\(config.resolution.width), initial-scale=0.1, minimum-scale=0.1, maximum-scale=5.0, user-scalable=yes\">"
            : "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">"

        return """
<!DOCTYPE html>
<html lang="de">
<head>
  <meta charset="UTF-8">
  \(viewportTag)
  <title>FullDesk Browser</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      min-height: 100vh;
      font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Segoe UI", sans-serif;
      background: radial-gradient(circle at top center, #1e293b 0%, #0f172a 55%, #020617 100%);
      color: #f1f5f9;
      display: flex;
      flex-direction: column;
      align-items: center;
      padding: 64px 32px;
    }
    .container { width: 100%; max-width: 1120px; display: flex; flex-direction: column; gap: 32px; }
    .hero { text-align: center; padding: 20px 0; }
    .logo {
      display: inline-flex; align-items: center; justify-content: center;
      width: 84px; height: 84px; border-radius: 24px;
      background: linear-gradient(135deg, #2563eb, #06b6d4);
      font-size: 36px; font-weight: 800; color: #fff;
      box-shadow: 0 20px 50px rgba(37, 99, 235, 0.35);
      margin-bottom: 20px;
    }
    h1 { font-size: 46px; font-weight: 700; letter-spacing: -0.02em; margin-bottom: 12px; }
    .subtitle { font-size: 22px; color: #94a3b8; }
    .badge {
      display: inline-flex; align-items: center; gap: 10px;
      margin-top: 22px; padding: 10px 22px; border-radius: 999px;
      background: rgba(15, 23, 42, 0.8);
      border: 1px solid rgba(148, 163, 184, 0.25);
      font-size: 18px; color: \(modeColor); font-weight: 600;
    }
    .dot {
      width: 12px; height: 12px; border-radius: 50%;
      background: \(modeColor); box-shadow: 0 0 12px \(modeColor);
    }
    .shortcuts { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 18px; }
    .card {
      display: flex; flex-direction: column; gap: 8px; padding: 24px;
      border-radius: 20px; background: rgba(30, 41, 59, 0.72);
      border: 1px solid rgba(148, 163, 184, 0.16);
      text-decoration: none; color: #f8fafc;
      transition: transform 0.15s ease, border-color 0.15s ease, background 0.15s ease;
    }
    .card:hover { transform: translateY(-3px); border-color: #38bdf8; background: rgba(30, 41, 59, 0.96); }
    .card-title { font-size: 22px; font-weight: 600; }
    .card-url { font-size: 16px; color: #94a3b8; }
    .diag {
      padding: 28px; border-radius: 22px;
      background: rgba(15, 23, 42, 0.88);
      border: 1px solid rgba(56, 189, 248, 0.22);
    }
    .diag h2 { font-size: 22px; color: #e2e8f0; margin-bottom: 18px; }
    .diag-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); gap: 14px; }
    .metric { background: rgba(30, 41, 59, 0.55); border-radius: 14px; padding: 16px 18px; }
    .metric-label { font-size: 14px; color: #94a3b8; margin-bottom: 6px; text-transform: uppercase; letter-spacing: 0.05em; }
    .metric-value { font-size: 20px; font-weight: 600; color: #38bdf8; word-break: break-word; }
    .ua-box {
      margin-top: 16px; padding: 14px 16px; border-radius: 12px;
      background: rgba(2, 6, 23, 0.7);
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
      font-size: 14px; color: #cbd5e1; word-break: break-all;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="hero">
      <div class="logo">FD</div>
      <h1>FullDesk Browser</h1>
      <p class="subtitle">Echtes Desktop-Rendering direkt auf deinem iPhone</p>
      <div class="badge"><span class="dot"></span>\(modeLabel)</div>
    </div>

    <div class="shortcuts">
      <a class="card" href="https://de.wikipedia.org"><span class="card-title">Wikipedia</span><span class="card-url">de.wikipedia.org</span></a>
      <a class="card" href="https://www.youtube.com"><span class="card-title">YouTube</span><span class="card-url">www.youtube.com</span></a>
      <a class="card" href="https://github.com"><span class="card-title">GitHub</span><span class="card-url">github.com</span></a>
      <a class="card" href="https://news.ycombinator.com"><span class="card-title">Hacker News</span><span class="card-url">news.ycombinator.com</span></a>
      <a class="card" href="https://www.orf.at"><span class="card-title">ORF.at</span><span class="card-url">www.orf.at</span></a>
      <a class="card" href="https://www.derstandard.at"><span class="card-title">DER STANDARD</span><span class="card-url">www.derstandard.at</span></a>
      <a class="card" href="https://developer.mozilla.org"><span class="card-title">MDN Web Docs</span><span class="card-url">developer.mozilla.org</span></a>
      <a class="card" href="https://www.whatismybrowser.com"><span class="card-title">Browser-Check</span><span class="card-url">whatismybrowser.com</span></a>
    </div>

    <div class="diag">
      <h2>Live-Diagnose (So sieht dich jede Website)</h2>
      <div class="diag-grid">
        <div class="metric"><div class="metric-label">Viewport (CSS)</div><div class="metric-value" id="m-viewport">…</div></div>
        <div class="metric"><div class="metric-label">Bildschirm (screen)</div><div class="metric-value" id="m-screen">…</div></div>
        <div class="metric"><div class="metric-label">Plattform / Touch</div><div class="metric-value" id="m-platform">…</div></div>
        <div class="metric"><div class="metric-label">Hover / Feiner Zeiger</div><div class="metric-value" id="m-hover">…</div></div>
      </div>
      <div class="ua-box" id="m-ua">User-Agent wird geladen…</div>
    </div>
  </div>

  <script>
    function updateDiag() {
      document.getElementById('m-viewport').textContent = window.innerWidth + ' × ' + window.innerHeight + ' px';
      document.getElementById('m-screen').textContent = screen.width + ' × ' + screen.height + ' (DPR ' + window.devicePixelRatio + ')';
      document.getElementById('m-platform').textContent = navigator.platform + ' · Touch: ' + navigator.maxTouchPoints;
      var hoverOk = window.matchMedia && window.matchMedia('(hover: hover)').matches;
      var fineOk = window.matchMedia && window.matchMedia('(pointer: fine)').matches;
      document.getElementById('m-hover').textContent = (hoverOk ? 'Ja' : 'Nein') + ' / ' + (fineOk ? 'Ja' : 'Nein');
      document.getElementById('m-ua').textContent = navigator.userAgent;
    }
    updateDiag();
    window.addEventListener('resize', updateDiag);
    setTimeout(updateDiag, 300);
  </script>
</body>
</html>
"""
    }
}
