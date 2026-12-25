{
  nixpkgs.allowedUnfreePackages = [
    "soloist"
  ];
  flake.modules.homeManager.base =
    {
      linux,
      pkgs,
      lib,
      ...
    }:
    let
      soloistDeviceName = "spotify-player-soloist";
    in
    {
      home.packages = lib.optionals linux [
        pkgs.soloist
        (pkgs.writeShellApplication {
          name = "spotify_player";
          runtimeInputs = [ pkgs.coreutils ];
          text = ''
            device="${soloistDeviceName}"
            player="${pkgs.spotify-player}/bin/spotify_player"

            # Pass CLI subcommands straight through; only the bare launch needs a preflight.
            if [ "$#" -gt 0 ]; then
              exec "$player" "$@"
            fi

            # Reuse an already-running Soloist instance if one is available.
            if "$player" connect --name "$device" >/dev/null 2>&1; then
              exec "$player"
            fi

            # Otherwise make sure the one-time API key setup has been done.
            key_file="''${XDG_DATA_HOME:-$HOME/.local/share}/soloist/credentials/api_key"
            if [ ! -f "$key_file" ]; then
              echo "spotify_player: Spotify Soloist is not set up yet (missing $key_file)." >&2
              echo "  1. Create an API key: https://developer.spotify.com/dashboard/soloist" >&2
              echo "  2. Save it:  soloist setup-api-key" >&2
              echo "  3. Pair once: soloist -n $device --pair" >&2
              echo "  4. Launch:   spotify_player" >&2
              exit 1
            fi

            # Start the managed service and wait for Soloist to register.
            if ! "${pkgs.systemd}/bin/systemctl" --user start soloist.service; then
              echo "spotify_player: could not start soloist.service" >&2
              echo "Check: systemctl --user status soloist.service" >&2
              exit 1
            fi

            for _ in {1..20}; do
              if "$player" connect --name "$device" >/dev/null 2>&1; then
                exec "$player"
              fi
              sleep 1
            done

            echo "spotify_player: Soloist device '$device' did not appear" >&2
            echo "Check: systemctl --user status soloist.service" >&2
            echo "       journalctl --user -u soloist.service" >&2
            exit 1
          '';
        })
      ];
      programs.spotify-player = {
        enable = true;

        settings = {
          client_id = "73e718f6f9c1406ab30e138b489b9b7d";
          enable_streaming = "Never";
          theme = "rose-pine";
          notify_format = {
            summary = "{track}";
            body = "{artists} - {album}";
          };
          playback_refresh_duration_in_ms = 500;

          device = {
            volume = 40;
            bitrate = 320;
          };
          layout = {
            playback_window_position = "Bottom";
            library = {
              playlist_percent = 60;
              album_percent = 20;
            };
          };
        };

        themes = [
          {
            name = "rose-pine";

            palette = {
              background = "#191724";
              foreground = "#e0def4";
              black = "#21202e";
              blue = "#31748f";
              cyan = "#9ccfd8";
              green = "#9ccfd8";
              magenta = "#c4a7e7";
              red = "#eb6f92";
              white = "#e0def4";
              yellow = "#f6c177";
              bright_black = "#1e1e2e";
              bright_blue = "#89b4fa";
              bright_cyan = "#89dceb";
              bright_green = "#a6e3a1";
              bright_magenta = "#cba6f7";
              bright_red = "#f38ba8";
              bright_white = "#cdd6f4";
              bright_yellow = "#f9e2af";
            };

            component_style = {
              selection = {
                bg = "#403d52";
                modifiers = [ "Bold" ];
              };
              block_title.fg = "Magenta";
              playback_track = {
                fg = "#ebbcba";
                modifiers = [ "Bold" ];
              };
              playback_album.fg = "Yellow";
              playback_metadata.fg = "Blue";
              playback_progress_bar = {
                bg = "#1f1d2e";
                fg = "#c4a7e7";
              };
              current_playing = {
                fg = "#ebbcba";
                modifiers = [ "Bold" ];
              };
              page_desc = {
                fg = "#ebbcba";
                modifiers = [ "Bold" ];
              };
              table_header.fg = "Blue";
              border = { };
              playback_status = {
                fg = "#ebbcba";
                modifiers = [ "Bold" ];
              };
              playback_artists = {
                fg = "#ebbcba";
                modifiers = [ "Bold" ];
              };
              playlist_desc.fg = "Cyan";
            };
          }
        ];
      }
      // lib.optionalAttrs linux {
        package = null;
      };
    }
    // lib.optionalAttrs linux {
      systemd.user.services.soloist = {
        Unit = {
          Description = "Spotify Soloist Connect player";
          After = [
            "graphical-session.target"
            "pipewire.service"
            "pipewire-pulse.service"
            "wireplumber.service"
          ];
          PartOf = [ "graphical-session.target" ];
          ConditionPathExists = "%h/.local/share/soloist/credentials/api_key";
        };
        Service = {
          ExecStart = "${pkgs.soloist}/bin/soloist -n ${soloistDeviceName}";
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
