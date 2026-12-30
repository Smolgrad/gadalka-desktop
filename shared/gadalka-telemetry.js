/**
 * GadalkaTelemetry — Universal First-Party Self-Learning Telemetry Helper
 * for Desktop WebViews (macOS/Windows/Linux) & Smart TV / Web Clients.
 * 100% first-party, 0 third-party trackers, 0 PII, anonymous sessionId per launch.
 */
(function (root) {
  'use strict';

  var DEFAULT_ENDPOINT = 'https://api.app.gadalka.tv/v1/analytics';
  var EMAIL_RE = /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi;
  var PHONE_RE = /(?:\+?\d[\d\s()-]{8,}\d)/g;
  var JWT_RE = /\beyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\b/g;

  function makeSessionId() {
    try {
      if (root.crypto && typeof root.crypto.randomUUID === 'function') {
        return root.crypto.randomUUID().toLowerCase();
      }
    } catch (_e) {}
    return 'gd_' + Math.random().toString(36).slice(2, 10) + Date.now().toString(36);
  }

  function cleanToken(raw, fallback, maxLen) {
    if (typeof raw !== 'string') return fallback;
    var s = raw.trim();
    var qIdx = s.search(/[?#]/);
    if (qIdx >= 0) s = s.slice(0, qIdx);
    s = s.replace(JWT_RE, '').replace(EMAIL_RE, '').replace(PHONE_RE, '').trim();
    s = s.toLowerCase().replace(/[^a-z0-9_.:/-]/g, '_').slice(0, maxLen || 64);
    return s || fallback;
  }

  function createTelemetry(config) {
    var cfg = config || {};
    var endpoint = (cfg.apiBase || DEFAULT_ENDPOINT).replace(/\/+$/, '');
    var appId = cleanToken(cfg.appId || 'gadalka_desktop', 'gadalka_desktop', 40);
    var platform = cleanToken(cfg.platform || 'desktop_macos', 'pwa_web', 24);
    var country = cleanToken(cfg.country || 'ru', 'ru', 8);
    var lang = cleanToken(cfg.lang || 'ru', 'ru', 12);
    var sessionId = makeSessionId();

    var queue = [];
    var flushTimer = null;
    var activeScreen = null;
    var activeSince = 0;
    var maxScrollPct = 0;

    function send(events, useBeacon) {
      if (!events.length) return;
      var isSingle = events.length === 1;
      var url = endpoint + (isSingle ? '/event' : '/batch');
      var body = JSON.stringify(isSingle ? events[0] : { events: events });
      try {
        if (useBeacon && root.navigator && typeof root.navigator.sendBeacon === 'function' && typeof Blob === 'function') {
          if (root.navigator.sendBeacon(url, new Blob([body], { type: 'text/plain;charset=UTF-8' }))) {
            return;
          }
        }
        if (typeof root.fetch === 'function') {
          root.fetch(url, {
            method: 'POST',
            headers: { 'content-type': 'application/json' },
            body: body,
            keepalive: true,
          }).catch(function () {});
        }
      } catch (_e) {}
    }

    function flush(useBeacon) {
      if (flushTimer) {
        clearTimeout(flushTimer);
        flushTimer = null;
      }
      while (queue.length > 0) {
        send(queue.splice(0, 50), Boolean(useBeacon));
      }
    }

    function track(eventType, target, opts) {
      var o = opts || {};
      var ev = {
        appId: appId,
        eventType: cleanToken(eventType, 'tab_click', 40),
        target: cleanToken(target, 'unknown', 64),
        country: cleanToken(o.country || country, country, 8),
        lang: cleanToken(o.lang || lang, lang, 12),
        platform: platform,
        sessionId: sessionId,
      };
      if (o.screen) ev.screen = cleanToken(o.screen, 'unknown', 48);
      if (typeof o.durationSec === 'number' && o.durationSec > 0) {
        ev.durationSec = Math.min(7200, Math.round(o.durationSec));
      }
      if (typeof o.scrollDepthPct === 'number' && isFinite(o.scrollDepthPct)) {
        ev.scrollDepthPct = Math.max(0, Math.min(100, Math.round(o.scrollDepthPct)));
      }
      if (typeof o.valueNum === 'number' && isFinite(o.valueNum)) {
        ev.valueNum = Math.round(o.valueNum * 100) / 100;
      }
      if (o.metaTag) ev.metaTag = cleanToken(o.metaTag, 'meta', 64);

      queue.push(ev);
      if (queue.length >= 10 || ev.eventType === 'app_open' || ev.eventType === 'tatiana_chat_click') {
        flush(false);
      } else if (!flushTimer) {
        flushTimer = setTimeout(function () {
          flushTimer = null;
          flush(false);
        }, 3500);
      }
    }

    function enterScreen(screenName, metaTag) {
      var now = Date.now();
      if (activeScreen && activeSince > 0) {
        var sec = Math.round((now - activeSince) / 1000);
        if (sec > 0) {
          track('screen_dwell', activeScreen, {
            screen: activeScreen,
            durationSec: sec,
            scrollDepthPct: maxScrollPct > 0 ? maxScrollPct : undefined,
            metaTag: metaTag,
          });
        }
      }
      activeScreen = cleanToken(screenName, 'home', 48);
      activeSince = now;
      maxScrollPct = 0;
    }

    function recordScroll(pct) {
      if (typeof pct === 'number' && isFinite(pct)) {
        maxScrollPct = Math.max(maxScrollPct, Math.max(0, Math.min(100, Math.round(pct))));
      }
    }

    try {
      if (root.document && typeof root.document.addEventListener === 'function') {
        root.document.addEventListener('visibilitychange', function () {
          if (root.document.visibilityState === 'hidden') {
            if (activeScreen && activeSince > 0) {
              var sec = Math.round((Date.now() - activeSince) / 1000);
              if (sec > 0) {
                track('screen_dwell', activeScreen, {
                  screen: activeScreen,
                  durationSec: sec,
                  scrollDepthPct: maxScrollPct > 0 ? maxScrollPct : undefined,
                });
                activeSince = Date.now();
              }
            }
            flush(true);
          }
        });
      }
      if (typeof root.addEventListener === 'function') {
        root.addEventListener('pagehide', function () {
          flush(true);
        });
      }
    } catch (_e) {}

    return {
      sessionId: sessionId,
      track: track,
      enterScreen: enterScreen,
      recordScroll: recordScroll,
      flush: flush,
    };
  }

  root.GadalkaTelemetry = { create: createTelemetry };
  if (typeof module !== 'undefined' && module.exports) {
    module.exports = { createTelemetry: createTelemetry };
  }
})(typeof globalThis !== 'undefined' ? globalThis : window);
