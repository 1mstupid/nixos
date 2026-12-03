{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.firefox = {pkgs, ...}: {
    # Install KeePassXC system-wide
    environment.systemPackages = with pkgs; [
      keepassxc
    ];

    programs.firefox = {
      enable = true;
      package = pkgs.firefox-bin;

      # Allow Firefox to communicate with the local KeePassXC desktop app
      nativeMessagingHosts.packages = with pkgs; [
        keepassxc
      ];

      # High-value privacy tweaks & UI/AI debloating
      preferences = {
        # Anti-fingerprinting & privacy
        "network.http.referer.XOriginTrimmingPolicy" = 2;
        "webgl.disabled" = true;
        "geo.enabled" = false;
        "dom.battery.enabled" = false;
        "device.sensors.enabled" = false;
        "network.prefetch-next" = false;

        # UI & background debloating
        "browser.ml.chat.enabled" = false;
        "browser.ml.enable" = false;
        "browser.tabs.firefox-view" = false;
        "extensions.htmlaboutaddons.recommendations.enabled" = false;
        "browser.newtabpage.activity-stream.feeds.topsites" = false;
        "browser.newtabpage.activity-stream.showSponsored" = false;
        "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
        "browser.aboutConfig.showWarning" = false;
      };

      # Enterprise policies for hardening, extensions, and debloating
      policies = {
        Homepage = {
          URL = "https://4get.nadeko.net";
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
        ExtensionSettings = {
          "uBlock0@raymondhill.net" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
            installation_mode = "force_installed";
          };
          "keepassxc-browser@keepassxc.org" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/keepassxc-browser/latest.xpi";
            installation_mode = "force_installed";
          };
        };

        # Telemetry, credentials, and account stripping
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

        # Network & UI hardening
        NetworkPrediction = false;
        CaptivePortal = false;
        DisablePocket = true;
        DisplayBookmarksToolbar = "never";
        HttpsOnlyMode = "force_enabled";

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
          Cookies = true;
          Downloads = true;
          Cache = true;
          FormDATA = true;
          Sessions = true;
          SiteSettings = true;
          OfflineApps = true;
          Locked = true;
        };

        # New Tab, URL bar, and onboarding debloating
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
      };
    };
  };
}
