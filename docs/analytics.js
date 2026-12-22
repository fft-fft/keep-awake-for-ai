/* Keep Awake site analytics. No-op unless the page config provides a US project key. */
(function () {
  var config = window.KEEP_AWAKE_POSTHOG || {};
  var key = typeof config.key === "string" ? config.key : "";
  if (!/^phc_[A-Za-z0-9]+$/.test(key)) return;
  if (config.apiHost !== "https://us.i.posthog.com") return;

  var probe = "";
  try {
    probe = new URLSearchParams(location.search).get("ka_probe") || "";
  } catch (error) {
    probe = "";
  }
  if (!config.allowProbe) probe = "";
  if (probe.length > 64) probe = probe.slice(0, 64);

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
      var page = { product: "keep-awake", surface: "web" };
      if (probe) page.probe_marker = probe;
      ph.capture("$pageview", page);
      if (probe) {
        ph.capture("keep_awake_posthog_probe", {
          product: "keep-awake",
          surface: "web",
          probe_marker: probe
        });
      }
    }
  });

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
    var props = { product: "keep-awake", surface: "web", file: file, placement: placement };
    if (probe) props.probe_marker = probe;
    try {
      posthog.capture("download_clicked", props, { transport: "sendBeacon" });
    } catch (error) {
      try { posthog.capture("download_clicked", props); } catch (again) {}
    }
  }, true);
})();
