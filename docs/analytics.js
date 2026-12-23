/* Keep Awake site analytics. No-op unless the page config provides a US project key. */
(function () {
  var config = window.KEEP_AWAKE_POSTHOG || {};
  var key = typeof config.key === "string" ? config.key : "";
  if (!/^phc_[A-Za-z0-9]+$/.test(key)) return;
  if (config.apiHost !== "https://us.i.posthog.com") return;

  var product = "keep-awake";
  var surface = "web";
  var distinctKey = "fft-ph-keep-awake";
  var probe = "";
  try {
    probe = new URLSearchParams(location.search).get("ka_probe") || "";
  } catch (error) {
    probe = "";
  }
  if (!config.allowProbe) probe = "";
  if (probe.length > 64) probe = probe.slice(0, 64);

  function uuid() {
    try {
      if (crypto && crypto.randomUUID) return crypto.randomUUID();
    } catch (error) {}
    return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, function (ch) {
      var n = (Math.random() * 16) | 0;
      return (ch === "x" ? n : (n & 0x3) | 0x8).toString(16);
    });
  }

  function distinctId() {
    try {
      var existing = localStorage.getItem(distinctKey);
      if (existing) return existing;
      var fresh = uuid();
      localStorage.setItem(distinctKey, fresh);
      return fresh;
    } catch (error) {
      return uuid();
    }
  }

  function props(extra) {
    var out = {
      product: product,
      surface: surface,
      $current_url: location.href,
      $pathname: location.pathname,
      $host: location.host
    };
    if (probe) out.probe_marker = probe;
    if (extra) {
      Object.keys(extra).forEach(function (name) {
        out[name] = extra[name];
      });
    }
    return out;
  }

  function directCapture(event, extra) {
    var payload = JSON.stringify({
      api_key: key,
      event: event,
      distinct_id: distinctId(),
      properties: props(extra)
    });
    try {
      if (navigator.sendBeacon) {
        var blob = new Blob([payload], { type: "application/json" });
        if (navigator.sendBeacon(config.apiHost + "/capture/", blob)) return;
      }
    } catch (error) {}
    try {
      fetch(config.apiHost + "/capture/", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: payload,
        keepalive: true,
        mode: "cors"
      }).catch(function () {});
    } catch (error) {}
  }

  function sdkReady() {
    return window.posthog && typeof window.posthog.capture === "function" && window.posthog.__loaded;
  }

  function capture(event, extra) {
    var data = props(extra);
    if (sdkReady()) {
      try {
        window.posthog.capture(event, data, { transport: "sendBeacon" });
        return;
      } catch (error) {
        try {
          window.posthog.capture(event, data);
          return;
        } catch (again) {}
      }
    }
    directCapture(event, extra);
  }

  !function (t, e) {
    var o, n, p, r;
    if (e.__SV) return;
    window.posthog = e;
    e._i = [];
    e.init = function (i, s, a) {
      function g(target, name) {
        var parts = name.split(".");
        if (parts.length === 2) {
          target = target[parts[0]];
          name = parts[1];
        }
        target[name] = function () {
          target.push([name].concat(Array.prototype.slice.call(arguments, 0)));
        };
      }
      p = t.createElement("script");
      p.type = "text/javascript";
      p.crossOrigin = "anonymous";
      p.async = true;
      p.src = s.api_host.replace(".i.posthog.com", "-assets.i.posthog.com") + "/static/array.js";
      r = t.getElementsByTagName("script")[0];
      r.parentNode.insertBefore(p, r);
      var u = e;
      if (typeof a !== "undefined") u = e[a] = [];
      else a = "posthog";
      u.people = u.people || [];
      u.toString = function (includePeople) {
        var name = "posthog";
        if (a !== "posthog") name += "." + a;
        if (!includePeople) name += " (stub)";
        return name;
      };
      u.people.toString = function () {
        return u.toString(1) + ".people (stub)";
      };
      o = "init capture register register_once register_for_session unregister unregister_for_session getFeatureFlag getFeatureFlagPayload isFeatureEnabled reloadFeatureFlags updateEarlyAccessFeatureEnrollment getEarlyAccessFeatures on onFeatureFlags onSurveysLoaded onSessionId getSurveys getActiveMatchingSurveys renderSurvey canRenderSurvey identify setPersonProperties group resetGroups setPersonPropertiesForFlags resetPersonPropertiesForFlags setGroupPropertiesForFlags resetGroupPropertiesForFlags reset get_distinct_id getGroups get_session_id get_session_replay_url alias set_config startSessionRecording stopSessionRecording sessionRecordingStarted captureException loadToolbar get_property getSessionProperty createPersonProfile opt_in_capturing opt_out_capturing has_opted_in_capturing has_opted_out_capturing clear_opt_in_out_capturing debug getPageViewId".split(" ");
      for (n = 0; n < o.length; n++) g(u, o[n]);
      e._i.push([i, s, a]);
    };
    e.__SV = 1;
  }(document, window.posthog || []);

  posthog.init(key, {
    api_host: config.apiHost,
    ui_host: "https://us.posthog.com",
    person_profiles: "identified_only",
    capture_pageview: false,
    capture_pageleave: false,
    autocapture: false,
    disable_session_recording: true,
    capture_exceptions: false,
    disable_surveys: true,
    persistence: "localStorage",
    advanced_disable_feature_flags: true,
    loaded: function (ph) {
      ph.register({ product: product, surface: surface });
    }
  });
  posthog.register({ product: product, surface: surface });
  capture("$pageview");
  if (probe) capture("keep_awake_posthog_probe");

  document.addEventListener("click", function (event) {
    var node = event.target;
    if (!node || !node.closest) return;
    var link = node.closest("a");
    if (!link) return;
    var href = link.href || "";
    if (href.indexOf("/releases/download/") === -1) return;
    var file = href.split("?")[0].split("#")[0].split("/").pop() || "unknown";
    var holder = link.closest("[data-i18n],[data-i18n-html]");
    var placement = link.getAttribute("data-i18n") || (holder && (holder.getAttribute("data-i18n") || holder.getAttribute("data-i18n-html"))) || "link";
    capture("download_clicked", { file: file, placement: placement });
  }, true);
})();
