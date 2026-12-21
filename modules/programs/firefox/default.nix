{...}: {
  flake.nixosModules.firefox = {pkgs, ...}: let
    userChromeCss = ./chrome/userChrome.css;
    # tridactylRc = ./tridactyl/tridactylrc;
    profilesIni = pkgs.writeText "profiles.ini" ''
      [General]
      StartWithLastProfile=1

      [Profile0]
      Name=default
      IsRelative=1
      Path=default
      Default=1
    '';

    itaImeDir = "/home/waltz/Projects/ita-ime-tracker";
    itaImePort = 2222;
  in {
    environment.systemPackages = with pkgs; [
      keepassxc
      python3
    ];

    systemd.user.tmpfiles.rules = [
      "d %h/.mozilla/firefox/default 0755 - - -"
      "d %h/.mozilla/firefox/default/chrome 0755 - - -"
      "L+ %h/.mozilla/firefox/default/chrome/userChrome.css - - - - ${userChromeCss}"
      "L %h/.mozilla/firefox/profiles.ini - - - - ${profilesIni}"
      # "d %h/.config/tridactyl 0755 - - - -"
      # "L+ %h/.config/tridactyl/tridactylrc - - - - ${tridactylRc}"
    ];

    systemd.user.services.ita-ime-tracker = {
      description = "Local ITA/IME Prep Tracker Server";
      wantedBy = ["graphical-session.target"];
      after = ["graphical-session.target"];
      serviceConfig = {
        ExecStart = "${pkgs.python3}/bin/python3 -m http.server ${toString itaImePort} --bind 127.0.0.1 --directory ${itaImeDir}";
        Restart = "on-failure";
      };
    };

    programs.firefox = {
      enable = true;
      package = pkgs.firefox-bin;

      # Register both KeePassXC and Tridactyl native messengers
      nativeMessagingHosts.packages = with pkgs; [
        keepassxc
        tridactyl-native
      ];

      preferences = {
        # Startup & session behavior (prevent crash/WM-kill session restore)
        "browser.startup.page" = 1;
        "browser.sessionstore.resume_from_crash" = false;
        "browser.sessionstore.max_tabs_undo" = 0;
        "browser.sessionstore.max_windows_undo" = 0;
        "privacy.clearOnShutdown_v2.browsingHistoryAndDownloads" = true;
        "privacy.clearOnShutdown_v2.sessions" = true;

        # Anti-fingerprinting & privacy
        "network.http.referer.XOriginTrimmingPolicy" = 2;
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        "webgl.disabled" = true;
        "geo.enabled" = false;
        "dom.battery.enabled" = false;
        "device.sensors.enabled" = false;
        "network.prefetch-next" = false;
        "browser.send_pings" = false;
        "media.peerconnection.ice.default_address_only" = true;
        "dom.security.https_only_mode_send_http_background_request" = false;
        "security.webauth.u2f" = true;
        "security.webauth.webauthn" = true;

        # UI, telemetry & background debloating
        "datareporting.healthreport.uploadEnabled" = false;
        "app.normandy.enabled" = false;
        "browser.ml.chat.enabled" = false;
        "browser.ml.enable" = false;
        "browser.tabs.firefox-view" = false;
        "javascript.enabled" = false;
        "extensions.htmlaboutaddons.recommendations.enabled" = false;
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.aboutConfig.showWarning" = false;
      };

      policies = {
        ExtensionSettings = {
          "ATBC@EasonWong" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/adaptive-tab-bar-colour/latest.xpi";
            installation_mode = "force_installed";
          };
          "uBlock0@raymondhill.net" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
            installation_mode = "force_installed";
          };
          "keepassxc-browser@keepassxc.org" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/keepassxc-browser/latest.xpi";
            installation_mode = "force_installed";
          };
          "tridactyl.vim@cmcaine.co.uk" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/tridactyl-vim/latest.xpi";
            installation_mode = "force_installed";
          };
        };

        DisableAppUpdate = true;
        DisableSystemAddonUpdates = true;
        DisableTelemetry = true;
        DisableFormHistory = true;
        PasswordManagerEnabled = false;
        SignonAutofillEnabled = false;
        DisableFirefoxAccounts = true;
        NoDefaultBookmarks = true;
        OfferToSaveLogins = false;
        OfferToSaveLoginsDefault = false;
        DisableSetDesktopBackground = true;
        DisableFeedbackCommands = true;
        DontCheckDefaultBrowser = true;

        NetworkPrediction = false;
        CaptivePortal = false;
        DisablePocket = true;
        DisplayBookmarksToolbar = "never";
        HttpsOnlyMode = "force_enabled";
        NewTabPage = false;

        EnableTrackingProtection = {
          Value = true;
          Locked = true;
          Cryptomining = true;
          Fingerprinting = true;
        };

        DNSOverHTTPS = {
          Enabled = true;
          ProviderURL = "https://dns.quad9.net/dns-query";
          Locked = true;
          Fallback = false;
        };
        SanitizeOnShutdown = {
          History = true;
          Cookies = false;
          Downloads = true;
          Cache = true;
          FormData = true;
          Sessions = true;
          SiteSettings = false;
          OfflineApps = true;
          Locked = true;
        };

        FirefoxHome = {
          Search = true;
          TopSites = false;
          SponsoredTopSites = false;
          Highlights = false;
          Pocket = false;
          SponsoredPocket = false;
          Snippets = false;
          Locked = true;
        };

        FirefoxSuggest = {
          WebSuggestions = false;
          SponsoredSuggestions = false;
          ImproveSuggest = false;
          Locked = true;
        };

        UserMessaging = {
          ExtensionRecommendations = false;
          FeatureRecommendations = false;
          UrlbarInterventions = false;
          SkipOnboarding = true;
          MoreFromMozilla = false;
          Locked = true;
        };

        Homepage = {
          URL = "http://127.0.0.1:${toString itaImePort}/index.html";
          Locked = true;
          StartPage = "homepage";
        };

        SearchEngines = {
          Default = "4get";
          PreventInstalls = true;
          Remove = [
            "Google"
            "Bing"
            "Amazon.com"
            "eBay"
            "Wikipedia (en)"
          ];
          Add = [
            {
              Name = "4get";
              URLTemplate = "https://4get.nadeko.net/web?s={searchTerms}";
              Method = "GET";
              IconURL = "https://4get.nadeko.net/favicon.ico";
              Alias = "@4get";
              Description = "4get privacy metasearch (nadeko.net)";
            }
          ];
        };
      };
    };
  };
}
