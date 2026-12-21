import Foundation
import WebKit

enum DesktopSpoofManager {

    /// Rewrites well-known mobile subdomains to desktop URLs when Desktop Mode is active.
    static func rewriteMobileURL(_ url: URL) -> URL? {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host?.lowercased() else {
            return nil
        }

        let newHost: String?
        if host.hasSuffix(".m.wikipedia.org") {
            newHost = host.replacingOccurrences(of: ".m.wikipedia.org", with: ".wikipedia.org")
        } else if host.hasSuffix(".m.wiktionary.org") {
            newHost = host.replacingOccurrences(of: ".m.wiktionary.org", with: ".wiktionary.org")
        } else {
            switch host {
            case "m.wikipedia.org": newHost = "www.wikipedia.org"
            case "m.youtube.com": newHost = "www.youtube.com"
            case "m.facebook.com", "touch.facebook.com": newHost = "www.facebook.com"
            case "mobile.twitter.com", "mobile.x.com": newHost = "x.com"
            case "m.imdb.com": newHost = "www.imdb.com"
            case "m.reddit.com": newHost = "www.reddit.com"
            case "m.twitch.tv": newHost = "www.twitch.tv"
            case "m.soundcloud.com": newHost = "soundcloud.com"
            case "m.vk.com": newHost = "vk.com"
            case "m.ebay.com": newHost = "www.ebay.com"
            case "m.ebay.de": newHost = "www.ebay.de"
            case "m.ebay.at": newHost = "www.ebay.at"
            case "m.spiegel.de": newHost = "www.spiegel.de"
            case "m.bild.de": newHost = "www.bild.de"
            case "m.focus.de": newHost = "www.focus.de"
            case "m.chip.de": newHost = "www.chip.de"
            case "m.orf.at": newHost = "orf.at"
            case "m.derstandard.at": newHost = "www.derstandard.at"
            default: newHost = nil
            }
        }

        guard let targetHost = newHost, targetHost != host,
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return nil
        }
        components.host = targetHost
        return components.url
    }

    /// Generates the document-start JavaScript payload that enforces true desktop viewport width
    /// (default 1920x1080), desktop screen metrics, navigator metadata, and fine-pointer hover queries.
    static func buildSpoofScript(for config: TabConfig) -> String {
        guard config.desktopMode else { return "" }

        let width = config.resolution.width
        let height = config.resolution.height
        let availHeight = max(height - 40, 480)
        let platform = config.platform
        let ua = platform.userAgent
        let isMacSafari = platform == .macOS

        return """
(function() {
  'use strict';
  if (window.__FULLDESK_CFG__ &&
      window.__FULLDESK_CFG__.w === \(width) &&
      window.__FULLDESK_CFG__.h === \(height) &&
      window.__FULLDESK_CFG__.p === '\(platform.rawValue)') {
    if (typeof window.__FULLDESK_APPLY_VIEWPORT__ === 'function') {
      window.__FULLDESK_APPLY_VIEWPORT__();
    }
    return;
  }

  window.__FULLDESK_CFG__ = { w: \(width), h: \(height), p: '\(platform.rawValue)' };

  var DESK_W = \(width);
  var DESK_H = \(height);
  var AVAIL_H = \(availHeight);
  var DESK_UA = '\(ua)';
  var NAV_PLATFORM = '\(platform.navigatorPlatform)';
  var CH_PLATFORM = '\(platform.chPlatform)';
  var CH_PLATFORM_VER = '\(platform.chPlatformVersion)';
  var CH_ARCH = '\(platform.chArchitecture)';
  var IS_MAC_SAFARI = \(isMacSafari ? "true" : "false");

  function safeDefine(obj, prop, getter) {
    try {
      Object.defineProperty(obj, prop, {
        get: getter,
        configurable: true,
        enumerable: true
      });
    } catch (e) {}
  }

  // 1. Force desktop layout viewport width (e.g. 1920px) so CSS media queries trigger desktop layouts
  var VIEWPORT_CONTENT = 'width=' + DESK_W + ', initial-scale=0.1, minimum-scale=0.1, maximum-scale=5.0, user-scalable=yes';
  var viewportApplying = false;

  function applyViewportMeta() {
    if (viewportApplying) return;
    viewportApplying = true;
    try {
      var head = document.head || document.getElementsByTagName('head')[0];
      if (!head) return;
      var metas = head.querySelectorAll('meta[name="viewport" i]');
      if (metas.length === 0) {
        var meta = document.createElement('meta');
        meta.name = 'viewport';
        meta.content = VIEWPORT_CONTENT;
        meta.setAttribute('data-fulldesk', '1');
        head.insertBefore(meta, head.firstChild);
      } else {
        for (var i = 0; i < metas.length; i++) {
          if (i === 0) {
            if (metas[i].getAttribute('content') !== VIEWPORT_CONTENT) {
              metas[i].setAttribute('content', VIEWPORT_CONTENT);
            }
          } else if (metas[i].parentNode) {
            metas[i].parentNode.removeChild(metas[i]);
          }
        }
      }
    } catch (e) {
    } finally {
      viewportApplying = false;
    }
  }

  window.__FULLDESK_APPLY_VIEWPORT__ = applyViewportMeta;
  applyViewportMeta();

  try {
    var observer = new MutationObserver(function() {
      applyViewportMeta();
    });
    observer.observe(document.documentElement || document, {
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ['content', 'name']
    });
  } catch (e) {}

  document.addEventListener('DOMContentLoaded', applyViewportMeta, true);
  window.addEventListener('load', applyViewportMeta, true);

  // 2. Spoof Navigator properties
  try {
    var navProto = Object.getPrototypeOf(navigator) || navigator;
    safeDefine(navProto, 'userAgent', function() { return DESK_UA; });
    safeDefine(navProto, 'appVersion', function() { return DESK_UA.replace('Mozilla/', ''); });
    safeDefine(navProto, 'platform', function() { return NAV_PLATFORM; });
    safeDefine(navProto, 'vendor', function() { return IS_MAC_SAFARI ? 'Apple Computer, Inc.' : 'Google Inc.'; });
    safeDefine(navProto, 'maxTouchPoints', function() { return 0; });
    safeDefine(navProto, 'hardwareConcurrency', function() { return 8; });

    if (!IS_MAC_SAFARI) {
      var brands = [
        { brand: 'Chromium', version: '131' },
        { brand: 'Google Chrome', version: '131' },
        { brand: 'Not-A.Brand', version: '99' }
      ];
      var fullVersionList = [
        { brand: 'Chromium', version: '131.0.0.0' },
        { brand: 'Google Chrome', version: '131.0.0.0' },
        { brand: 'Not-A.Brand', version: '99.0.0.0' }
      ];
      var uaData = {
        brands: brands,
        mobile: false,
        platform: CH_PLATFORM,
        getHighEntropyValues: function(hints) {
          var res = { brands: brands, mobile: false, platform: CH_PLATFORM };
          if (Array.isArray(hints)) {
            hints.forEach(function(h) {
              if (h === 'architecture') res.architecture = CH_ARCH;
              else if (h === 'bitness') res.bitness = '64';
              else if (h === 'fullVersionList') res.fullVersionList = fullVersionList;
              else if (h === 'uaFullVersion') res.uaFullVersion = '131.0.0.0';
              else if (h === 'platformVersion') res.platformVersion = CH_PLATFORM_VER;
              else if (h === 'model') res.model = '';
              else if (h === 'wow64') res.wow64 = false;
            });
          }
          return Promise.resolve(res);
        },
        toJSON: function() {
          return { brands: brands, mobile: false, platform: CH_PLATFORM };
        }
      };
      safeDefine(navProto, 'userAgentData', function() { return uaData; });
    }
  } catch (e) {}

  // 3. Spoof Screen & Window outer metrics
  try {
    var scrProto = Object.getPrototypeOf(screen) || screen;
    safeDefine(scrProto, 'width', function() { return DESK_W; });
    safeDefine(scrProto, 'height', function() { return DESK_H; });
    safeDefine(scrProto, 'availWidth', function() { return DESK_W; });
    safeDefine(scrProto, 'availHeight', function() { return AVAIL_H; });
    safeDefine(scrProto, 'colorDepth', function() { return 24; });
    safeDefine(scrProto, 'pixelDepth', function() { return 24; });

    safeDefine(window, 'outerWidth', function() { return DESK_W; });
    safeDefine(window, 'outerHeight', function() { return AVAIL_H; });
    safeDefine(window, 'devicePixelRatio', function() { return 1; });

    if (screen.orientation) {
      safeDefine(screen.orientation, 'type', function() { return 'landscape-primary'; });
      safeDefine(screen.orientation, 'angle', function() { return 0; });
    }
  } catch (e) {}

  // 4. Spoof hover & fine pointer media queries in JS
  try {
    if (typeof window.matchMedia === 'function') {
      var origMatchMedia = window.matchMedia.bind(window);
      window.matchMedia = function(query) {
        var q = String(query || '').toLowerCase().replace(/\\s+/g, '');
        var forced = null;
        if (q === '(hover:hover)' || q === '(any-hover:hover)' ||
            q === '(pointer:fine)' || q === '(any-pointer:fine)') {
          forced = true;
        } else if (q === '(hover:none)' || q === '(any-hover:none)' ||
                   q === '(pointer:coarse)' || q === '(any-pointer:coarse)') {
          forced = false;
        }
        var mql = origMatchMedia(query);
        if (forced === null) return mql;
        return {
          matches: forced,
          media: mql.media,
          onchange: null,
          addListener: function() {},
          removeListener: function() {},
          addEventListener: function() {},
          removeEventListener: function() {},
          dispatchEvent: function() { return false; }
        };
      };
    }
  } catch (e) {}

  // 5. Virtual mouse helper for Trackpad hover/click/contextmenu/scroll
  var lastHovered = null;
  function getCoords(nx, ny) {
    var vv = window.visualViewport;
    var w = vv ? vv.width : window.innerWidth;
    var h = vv ? vv.height : window.innerHeight;
    return { x: Math.max(0, Math.min(w - 1, nx * w)), y: Math.max(0, Math.min(h - 1, ny * h)) };
  }

  function makeMouseEvent(type, x, y, button) {
    return new MouseEvent(type, {
      bubbles: true,
      cancelable: true,
      view: window,
      clientX: x,
      clientY: y,
      screenX: x,
      screenY: y,
      button: button || 0,
      buttons: type === 'mousedown' ? (button === 2 ? 2 : 1) : 0
    });
  }

  function makePointerEvent(type, x, y, button) {
    if (typeof PointerEvent !== 'function') return makeMouseEvent(type, x, y, button);
    return new PointerEvent(type, {
      bubbles: true,
      cancelable: true,
      view: window,
      clientX: x,
      clientY: y,
      screenX: x,
      screenY: y,
      pointerId: 1,
      pointerType: 'mouse',
      isPrimary: true,
      button: button || 0,
      buttons: type === 'pointerdown' ? (button === 2 ? 2 : 1) : 0
    });
  }

  window.__FULLDESK_MOUSE__ = {
    move: function(nx, ny) {
      var pt = getCoords(nx, ny);
      var el = document.elementFromPoint(pt.x, pt.y) || document.body;
      if (lastHovered && lastHovered !== el) {
        try {
          lastHovered.dispatchEvent(makePointerEvent('pointerout', pt.x, pt.y, 0));
          lastHovered.dispatchEvent(makePointerEvent('pointerleave', pt.x, pt.y, 0));
          lastHovered.dispatchEvent(makeMouseEvent('mouseout', pt.x, pt.y, 0));
          lastHovered.dispatchEvent(makeMouseEvent('mouseleave', pt.x, pt.y, 0));
        } catch (e) {}
      }
      if (el) {
        if (lastHovered !== el) {
          try {
            el.dispatchEvent(makePointerEvent('pointerover', pt.x, pt.y, 0));
            el.dispatchEvent(makePointerEvent('pointerenter', pt.x, pt.y, 0));
            el.dispatchEvent(makeMouseEvent('mouseover', pt.x, pt.y, 0));
            el.dispatchEvent(makeMouseEvent('mouseenter', pt.x, pt.y, 0));
          } catch (e) {}
          lastHovered = el;
        }
        try {
          el.dispatchEvent(makePointerEvent('pointermove', pt.x, pt.y, 0));
          el.dispatchEvent(makeMouseEvent('mousemove', pt.x, pt.y, 0));
        } catch (e) {}
      }
    },
    click: function(nx, ny) {
      var pt = getCoords(nx, ny);
      var el = document.elementFromPoint(pt.x, pt.y) || document.body;
      if (!el) return;
      try {
        el.dispatchEvent(makePointerEvent('pointerdown', pt.x, pt.y, 0));
        el.dispatchEvent(makeMouseEvent('mousedown', pt.x, pt.y, 0));
        if (typeof el.focus === 'function') {
          el.focus({ preventScroll: true });
        }
        el.dispatchEvent(makePointerEvent('pointerup', pt.x, pt.y, 0));
        el.dispatchEvent(makeMouseEvent('mouseup', pt.x, pt.y, 0));
        el.dispatchEvent(makeMouseEvent('click', pt.x, pt.y, 0));
      } catch (e) {}
    },
    rightClick: function(nx, ny) {
      var pt = getCoords(nx, ny);
      var el = document.elementFromPoint(pt.x, pt.y) || document.body;
      if (!el) return;
      try {
        el.dispatchEvent(makePointerEvent('pointerdown', pt.x, pt.y, 2));
        el.dispatchEvent(makeMouseEvent('mousedown', pt.x, pt.y, 2));
        el.dispatchEvent(makeMouseEvent('contextmenu', pt.x, pt.y, 2));
        el.dispatchEvent(makePointerEvent('pointerup', pt.x, pt.y, 2));
        el.dispatchEvent(makeMouseEvent('mouseup', pt.x, pt.y, 2));
      } catch (e) {}
    }
  };
})();
        """
    }

    /// Standalone virtual mouse script also injected in mobile mode so the trackpad works in both modes.
    static let fallbackMouseScript = """
(function() {
  if (window.__FULLDESK_MOUSE__) return;
  var lastHovered = null;
  function getCoords(nx, ny) {
    var vv = window.visualViewport;
    var w = vv ? vv.width : window.innerWidth;
    var h = vv ? vv.height : window.innerHeight;
    return { x: Math.max(0, Math.min(w - 1, nx * w)), y: Math.max(0, Math.min(h - 1, ny * h)) };
  }
  function makeMouse(type, x, y, btn) {
    return new MouseEvent(type, { bubbles: true, cancelable: true, view: window, clientX: x, clientY: y, button: btn || 0 });
  }
  window.__FULLDESK_MOUSE__ = {
    move: function(nx, ny) {
      var pt = getCoords(nx, ny);
      var el = document.elementFromPoint(pt.x, pt.y) || document.body;
      if (lastHovered && lastHovered !== el) {
        try { lastHovered.dispatchEvent(makeMouse('mouseout', pt.x, pt.y, 0)); } catch (e) {}
      }
      if (el) {
        if (lastHovered !== el) {
          try { el.dispatchEvent(makeMouse('mouseover', pt.x, pt.y, 0)); } catch (e) {}
          lastHovered = el;
        }
        try { el.dispatchEvent(makeMouse('mousemove', pt.x, pt.y, 0)); } catch (e) {}
      }
    },
    click: function(nx, ny) {
      var pt = getCoords(nx, ny);
      var el = document.elementFromPoint(pt.x, pt.y) || document.body;
      if (!el) return;
      try {
        el.dispatchEvent(makeMouse('mousedown', pt.x, pt.y, 0));
        if (typeof el.focus === 'function') el.focus({ preventScroll: true });
        el.dispatchEvent(makeMouse('mouseup', pt.x, pt.y, 0));
        el.dispatchEvent(makeMouse('click', pt.x, pt.y, 0));
      } catch (e) {}
    },
    rightClick: function(nx, ny) {
      var pt = getCoords(nx, ny);
      var el = document.elementFromPoint(pt.x, pt.y) || document.body;
      if (!el) return;
      try {
        el.dispatchEvent(makeMouse('mousedown', pt.x, pt.y, 2));
        el.dispatchEvent(makeMouse('contextmenu', pt.x, pt.y, 2));
        el.dispatchEvent(makeMouse('mouseup', pt.x, pt.y, 2));
      } catch (e) {}
    }
  };
})();
"""

    static func viewportGuardScript(for resolution: DesktopResolution) -> String {
        let w = resolution.width
        return """
(function() {
  var c = 'width=\(w), initial-scale=0.1, minimum-scale=0.1, maximum-scale=5.0, user-scalable=yes';
  var h = document.head || document.getElementsByTagName('head')[0];
  if (!h) return;
  var m = h.querySelector('meta[name="viewport" i]');
  if (!m) {
    m = document.createElement('meta');
    m.name = 'viewport';
    m.content = c;
    h.insertBefore(m, h.firstChild);
  } else if (m.getAttribute('content') !== c) {
    m.setAttribute('content', c);
  }
})();
"""
    }

    static func apply(to webView: WKWebView, config: TabConfig) {
        let ucc = webView.configuration.userContentController
        ucc.removeAllUserScripts()

        if config.desktopMode {
            webView.customUserAgent = config.platform.userAgent
            webView.configuration.defaultWebpagePreferences.preferredContentMode = .desktop
            let script = WKUserScript(
                source: buildSpoofScript(for: config),
                injectionTime: .atDocumentStart,
                forMainFrameOnly: false
            )
            ucc.addUserScript(script)
        } else {
            webView.customUserAgent = nil
            webView.configuration.defaultWebpagePreferences.preferredContentMode = .mobile
            let mouseOnly = WKUserScript(
                source: fallbackMouseScript,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            )
            ucc.addUserScript(mouseOnly)
        }
    }
}
