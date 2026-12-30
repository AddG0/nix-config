# Zen's enterprise policies: telemetry and nags off, tracking protection and preferences locked.
let
  mkLockedAttrs = builtins.mapAttrs (_: value: {
    Value = value;
    Status = "locked";
  });
in {
  AutofillAddressEnabled = false;
  AutofillCreditCardEnabled = false;
  DisableAppUpdate = true;
  DisableFeedbackCommands = true;
  DisableFirefoxStudies = true;
  DisablePocket = true;
  DisableTelemetry = true;
  DontCheckDefaultBrowser = true;
  NoDefaultBookmarks = true;
  OfferToSaveLogins = false;
  EnableTrackingProtection = {
    Value = true;
    Locked = true;
    Cryptomining = true;
    Fingerprinting = true;
  };
  SanitizeOnShutdown = {
    FormData = true;
    Cache = true;
  };
  Preferences = mkLockedAttrs {
    "browser.aboutConfig.showWarning" = false;
    "browser.tabs.warnOnClose" = false;
    "media.videocontrols.picture-in-picture.video-toggle.enabled" = true;
    "browser.gesture.swipe.left" = "";
    "browser.gesture.swipe.right" = ""; # empty: no swiping back or forward
    "browser.tabs.hoverPreview.enabled" = true;
    "browser.newtabpage.activity-stream.feeds.topsites" = false;
    "browser.topsites.contile.enabled" = false; # sponsored new-tab tiles

    "privacy.trackingprotection.enabled" = true;
    "privacy.trackingprotection.socialtracking.enabled" = true;
    "dom.security.https_only_mode" = true;

    "gfx.webrender.all" = true; # force GPU rendering

    # Firefox's HTTP/3 stack hangs on some Cloudflare sites (bugzilla.mozilla.org/show_bug.cgi?id=1700703).
    "network.http.http3.enabled" = false;

    # Kyber (post-quantum TLS key exchange) makes a ClientHello some networks silently drop, so sites hang (community.f-secure.com/en/discussion/128867).
    "security.tls.enable_kyber" = false;

    # Auto-enable sideloaded extensions (default 15 disables every scope).
    "extensions.autoDisableScopes" = 0;
  };
}
