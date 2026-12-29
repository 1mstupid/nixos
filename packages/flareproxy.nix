{pkgs}: let
  src = pkgs.fetchFromGitHub {
    owner = "mimnix";
    repo = "FlareProxy";
    rev = "2c30b368f07cd4cefbccbbe510d9e0a5791c8677";
    hash = "sha256-REPLACE_WITH_CONVERTED_HASH";
  };

  pythonEnv = pkgs.python3.withPackages (ps: [
    ps.requests
    ps.cryptography
  ]);

  app = pkgs.runCommand "flareproxy-app" {} ''
    mkdir -p $out/app
    cp ${src}/flareproxy.py $out/app/flareproxy.py
  '';
in
  pkgs.dockerTools.buildLayeredImage {
    name = "flareproxy";
    tag = "local";

    contents = [
      pythonEnv
      pkgs.cacert
      app
    ];

    config = {
      WorkingDir = "/app";

      Cmd = [
        "${pythonEnv}/bin/python"
        "/app/flareproxy.py"
      ];

      Env = [
        "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
        "PYTHONUNBUFFERED=1"
      ];

      ExposedPorts = {
        "8080/tcp" = {};
        "8443/tcp" = {};
      };
    };
  }
