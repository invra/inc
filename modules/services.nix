{ lib, config, ... }:
{
  flake.modules = {
    nixos.base =
      { pkgs, ... }:
      {
        users.users.${config.flake.meta.owner.username}.extraGroups = [
          "audio"
          "video"
        ];
        time.timeZone = "Australia/Sydney";
        hardware = {
          amdgpu.opencl.enable = true;
          graphics = {
            enable = true;
            enable32Bit = pkgs.stdenv.hostPlatform.isx86_64;
          };
        };
        services = {
          nginx = {
            enable = true;
            recommendedProxySettings = true;
            virtualHosts = {
              localhost = {
                locations."/".proxyPass = "http://unix:/run/gitlab/gitlab-workhorse.socket";
              };
            };
          };
          tailscale.enable = true;
          blueman.enable = true;
          udisks2.enable = true;
          gvfs.enable = true;
          fwupd.enable = true;
          libinput.enable = true;
          openssh = {
            enable = true;
            settings = {
              PasswordAuthentication = false;
              KbdInteractiveAuthentication = false;
              PubkeyAuthentication = true;
              PermitRootLogin = "no";
            };

            extraConfig = ''
              Match User vmmanager
                PermitTTY no
                AllowAgentForwarding no
                AllowTcpForwarding no
                X11Forwarding no
                PermitTunnel no
                PermitUserRC no
            '';
          };
          zerotierone.enable = true;
        };
        users.users.vmmanager = {
          isNormalUser = true;
          description = "Remote VM Manager";
          extraGroups = [ "libvirtd" ];
          shell = pkgs.bash;
          initialPassword = "password";
          openssh.authorizedKeys.keys = [
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIyQDOhH3zIRzK5ejFy2kJeScdBG2Nhnuo0+zK6e3m9B deracul@deracul"
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID6bPvUPQ5ySetCQG8000EabUwK1Sh/rg4ubgAgfuWFp invra@NixOS"
          ];
        };
        networking = {
          useNetworkd = true;
          wireless.enable = true;
          firewall = {
            enable = false;
            allowedTCPPorts = [
              22
              80
              443
              8080
            ];
          };
        };
        systemd = {
          targets.gitlab.wantedBy = lib.mkForce [ ];
          services = {
            gitlab-backup.environment.BACKUP = "dump";
            tailscaled.serviceConfig.Type = "idle";
          };
          network = {
            enable = true;
            wait-online.enable = false;
          };
        };
      };

    homeManager.base =
      { linux, pkgs, ... }:
      {
        xdg.dataFile = lib.optionalAttrs linux {
          "dbus-1/services/org.freedesktop.secrets.service".text = ''
            [D-BUS Service]
            Name=org.freedesktop.secrets
            Exec=${lib.getExe' pkgs.kdePackages.kwallet "ksecretd"}
          '';
        };

        services.udiskie = lib.optionalAttrs linux {
          enable = true;
          settings = {
            # workaround for
            # https://github.com/nix-community/home-manager/issues/632
            program_options.file_manager = "luciole";
          };
        };
      };
    darwin.base.services.tailscale.enable = true;
  };
}
