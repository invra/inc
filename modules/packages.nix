{
  self,
  lib,
  ...
}:
let
  polyModule =
    { pkgs, ... }:
    {
      environment = {
        systemPackages = with pkgs; [
          jack2
          home-manager
        ];

        shells = with pkgs; [
          bashInteractive
        ];
      };
    };
in
{
  nixpkgs.allowedUnfreePackages = [
    "bitwig-studio6"
    "steam"
    "steam-unwrapped"
  ];
  flake.modules = {
    darwin.base = polyModule;
    nixos.base =
      { pkgs, ... }:
      {
        imports = [ polyModule ];

        programs.nix-ld = {
          enable = true;
          # libraries = with pkgs; [ stdenv.cc.cc.lib ];
        };

        environment = {
          systemPackages = with pkgs; [
            xwayland-satellite
            pciutils
            lsof
          ];
        };

        programs = {
          obs-studio = {
            enable = true;
            enableVirtualCamera = true;
          };

          steam = {
            enable = true;
            remotePlay.openFirewall = true;
            dedicatedServer.openFirewall = true;
            localNetworkGameTransfers.openFirewall = true;

            extraCompatPackages = with pkgs; [
              steamtinkerlaunch
            ];
          };
        };
        documentation.nixos.enable = false;
      };

    homeManager.base =
      { pkgs, ... }:
      {
        home.packages =
          with pkgs;
          [
            self.packages.${pkgs.stdenv.system}.dev
            self.packages.${pkgs.stdenv.system}.certified-by-lincoln
            viu
            ffmpeg
            file
            fd
            unzip
            yt-dlp
            wget
            killall
            prismlauncher
          ]
          ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
            utm
          ]
          ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            wl-clipboard
            pavucontrol
            crosspipe
            blender
            wayvnc
            vlc
          ]
          ++ (lib.optionals (pkgs.stdenv.hostPlatform.isLinux && pkgs.stdenv.hostPlatform.isx86_64) [
            wineWow64Packages.stable
            bitwig-studio
            yabridgectl
            winetricks
            yabridge
            ente-auth
          ]);

        programs = {
          ripgrep.enable = true;
          btop = {
            enable = true;
            settings = {
              theme_background = false;
              color_theme = "TTY";
              vim_keys = true;
              update_ms = 1000;
              truecolor = true;
              temp_scale = "celsius";

              proc_aggregate = true;
            };
          };
        };
      };
  };
}
