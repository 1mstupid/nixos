{inputs, ...}: {
  flake.nixosModules.helium-browser = {pkgs, ...}: let
    keepassxcNativeMessagingHost = pkgs.writeText "org.keepassxc.keepassxc_browser.json" (builtins.toJSON {
      name = "org.keepassxc.keepassxc_browser";
      description = "KeePassXC integration with native messaging support";
      path = "${pkgs.keepassxc}/bin/keepassxc-proxy";
      type = "stdio";
      allowed_origins = [
        "chrome-extension://oboonakemofpalcgghocfoadofidjkkk/"
      ];
    });
  in {
    imports = [
      inputs.helium-browser.nixosModules.default
    ];

    # Register KeePassXC native messaging host for Chromium-based browsers
    environment.etc."chromium/native-messaging-hosts/org.keepassxc.keepassxc_browser.json".source =
      keepassxcNativeMessagingHost;

    # Also expose KeePassXC native messaging host in Helium's user config directory
    # and maintain a symlinked profile path for Chromium 136+ CDP remote debugging.
    systemd.user.tmpfiles.rules = [
      "d %h/.config/net.imput.helium 0755 - - -"
      "d %h/.config/net.imput.helium/NativeMessagingHosts 0755 - - -"
      "L+ %h/.config/net.imput.helium/NativeMessagingHosts/org.keepassxc.keepassxc_browser.json - - - - ${keepassxcNativeMessagingHost}"
      "L+ %h/.config/helium-cdp - - - - %h/.config/net.imput.helium"
    ];

    programs.helium = {
      enable = true;

      # Neru compatibility (AT-SPI2 DOM axtree), Wayland/Ozone auto detection,
      # and local CDP (127.0.0.1:9222) for Lumin Launcher live tab switching.
      flags = [
        "--force-renderer-accessibility"
        "--ozone-platform-hint=auto"
        "--remote-debugging-port=9222"
        "--user-data-dir=\\\${HOME}/.config/helium-cdp"
      ];

      policies = {
        HomepageIsNewTabPage = false;
        RestoreOnStartup = 4;

        # Sanitize on exit (mirroring Firefox SanitizeOnShutdown: keep cookies and site settings)
        ClearBrowsingDataOnExitList = [
          "browsing_history"
          "download_history"
          "cached_images_and_files"
          "autofill"
          "hosted_apps_data"
        ];

        # Privacy & anti-fingerprinting (note: do not force-block JS via DefaultJavaScriptSetting)
        BlockThirdPartyCookies = true;
        HttpsOnlyMode = "force_enabled";
        DnsOverHttpsMode = "secure";
        DnsOverHttpsTemplates = "https://dns.quad9.net/dns-query";
        BuiltInDnsClientEnabled = true;
        WebRtcIPHandling = "default_public_interface_only";
        DefaultGeolocationSetting = 2;
        DefaultSensorsSetting = 2;
        DefaultWebBluetoothGuardSetting = 2;
        DefaultWebUsbGuardSetting = 2;
        DefaultSerialGuardSetting = 2;
        Disable3DAPIs = true;

        # Debloat & disable telemetry, sync, passwords, and AI features
        BrowserSignin = 0;
        SyncDisabled = true;
        PasswordManagerEnabled = false;
        AutofillAddressEnabled = false;
        AutofillCreditCardEnabled = false;
        MetricsReportingEnabled = false;
        FeedbackSurveysEnabled = false;
        UserFeedbackAllowed = false;
        UrlKeyedAnonymizedDataCollectionEnabled = false;
        SearchSuggestEnabled = false;
        NetworkPredictionOptions = 2;
        DefaultBrowserSettingEnabled = false;
        BookmarkBarEnabled = false;
        PromotionalTabsEnabled = false;
        GenAiDefaultSettings = 2;
        ShoppingListEnabled = false;
        PaymentMethodQueryEnabled = false;
        SpellCheckServiceEnabled = false;
        TranslateEnabled = false;
        BackgroundModeEnabled = false;

        # Default search engine: 4get (mirroring Firefox SearchEngines)
        DefaultSearchProviderEnabled = true;
        DefaultSearchProviderName = "4get";
        DefaultSearchProviderKeyword = "@4get";
        DefaultSearchProviderSearchURL = "https://4get.nadeko.net/web?s={searchTerms}";
        DefaultSearchProviderIconURL = "https://4get.nadeko.net/favicon.ico";

        # Shared extensions (note: Helium ships uBlock Origin natively).
        # Use bare IDs (without `;https://clients2.google.com/service/update2/crx`) so Helium
        # resolves them via `kChromeWebstoreUpdateURL` and routes downloads through its proxy.
        ExtensionInstallForcelist = [
          # KeePassXC-Browser
          "oboonakemofpalcgghocfoadofidjkkk"
          # Vimium C (Chromium replacement for Tridactyl)
          "hfjbmagddngcpeloejdejnfgbamkjaeg"
        ];
      };
    };
  };
}
