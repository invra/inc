{ lib, config, ... }:
let
  polyModule =
    { pkgs, ... }:
    {
      users.users.${config.flake.meta.owner.username}.shell = pkgs.bash;
      programs.bash = {
        enable = true;
        interactiveShellInit = ''
          export NIX_SSL_CERT_FILE="${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
          export NIXPKGS_ALLOW_UNFREE=1;
          export VISUAL="${pkgs.helix}/bin/hx";
          export EDITOR="${pkgs.helix}/bin/hx";
          if ! [ "$TERM" = "dumb" ] && [ -z "$BASH_EXECUTION_STRING" ]; then
            exec ${pkgs.elvish}/bin/elvish
          fi
        '';
      };
      environment.systemPackages =
        with pkgs;
        [
          fastfetch
          alacritty
        ];
    };
in
{
  flake.modules = {
    nixos.base = {
      imports = [ polyModule ];
      console = {
        useXkbConfig = true;
        colors = [
          "191724"
          "eb6f92"
          "31748f"
          "f6c177"
          "9ccfd8"
          "c4a7e7"
          "ebbcba"
          "e0def4"
          "26233a"
          "eb6f92"
          "31748f"
          "f6c177"
          "9ccfd8"
          "c4a7e7"
          "ebbcba"
          "e0def4"
        ];
      };
    };
    darwin.base = {
      imports = [ polyModule ];

      users = {
        knownUsers = [ config.flake.meta.owner.username ];
        users.${config.flake.meta.owner.username} = {
          home = "/Users/${config.flake.meta.owner.username}";
          uid = 501;
        };
      };
    };
  };

  flake.modules.homeManager.base =
    {
      pkgs,
      linux,
      darwin,
      ...
    }:
    {
      home.file.".hushlogin".text = "";
      
      xdg.configFile."elvish/rc.elv".text = let
        aliases = {
          l = "ls -l";
          la = "ls -al";
          edit = "taskset -c 0-7 hx";
          fuckoff = "exit";
          doas = if darwin then "sudo" else "${pkgs.doas-sudo-shim}/bin/sudo";
          q = "exit";
        };

        elvishAliases = lib.concatStringsSep "\n" (
          lib.mapAttrsToList (name: cmd: "fn ${name} {|@a| ${cmd} $@a }") aliases
        );
      in ''
        #!/usr/bin/elvish
        use str
        use store
        use platform

        var cp = (${pkgs.carapace}/bin/carapace _carapace elvish | slurp)
        set cp = (str:replace 'carapace $c elvish' '${pkgs.carapace}/bin/carapace $c elvish' $cp)
        eval $cp
        var z = (${pkgs.zoxide}/bin/zoxide init elvish --cmd cd | slurp)
        set z = (str:replace 'zoxide add' '${pkgs.zoxide}/bin/zoxide add' $z)
        set z = (str:replace 'zoxide query' '${pkgs.zoxide}/bin/zoxide query' $z)
        eval $z
        set-env LS_COLORS (${pkgs.vivid}/bin/vivid generate rose-pine)

        ${elvishAliases}

        set edit:max-height = 15

        fn ls {|@args| e:ls -1 --color=auto $@args }

        set-env FZF_DEFAULT_OPTS (str:join ' ' [
          '--color=fg:#908caa,bg:-1,hl:#ebbcba'
          '--color=fg+:#e0def4,bg+:#26233a,hl+:#ebbcba'
          '--color=border:#403d52,header:#31748f,gutter:#26233a'
          '--color=spinner:#f6c177,info:#9ccfd8,separator:#403d52,scrollbar:#403d52'
          '--color=pointer:#c4a7e7,marker:#eb6f92,prompt:#ebbcba'
        ])

        set edit:insert:binding[Ctrl-R] = {
          try {
            var picked = (edit:command-history &cmd-only &dedup &newest-first |
              to-terminated "\x00" |
              ${pkgs.fzf}/bin/fzf --read0 --print0 --scheme=history --height=40% 2>/dev/tty |
              slurp)
            set edit:current-command = (str:trim-right $picked "\x00")
          } catch _ { }
        }

        set edit:insert:binding[Ctrl-L] = {
          try {
            var picked = (store:dirs | each {|d| put $d[path] } |
              to-terminated "\x00" |
              ${pkgs.fzf}/bin/fzf --read0 --scheme=path --height=40% 2>/dev/tty)
            set pwd = $picked
          } catch _ { }
        }

        set edit:insert:binding[Ctrl-T] = {
          try {
            var picked = (${pkgs.fzf}/bin/fzf --walker=file,dir,follow,hidden --scheme=path --height=40% --print0 </dev/tty 2>/dev/tty | slurp)
            edit:insert-at-dot (repr (str:trim-right $picked "\x00"))
          } catch _ { }
        }

        set edit:insert:binding[Alt-Backspace] = $edit:kill-word-left~

        set edit:insert:binding[Alt-,] = {
          try {
            var last = [(edit:command-history &cmd-only &newest-first)][0]
            var word = (edit:wordify $last |
              ${pkgs.fzf}/bin/fzf --height=40% 2>/dev/tty)
            edit:insert-at-dot $word
          } catch _ { }
        }

        fn du {|@paths| ${pkgs.dua}/bin/dua aggregate $@paths }

        fn prompts {
          var user = $E:USER
          var host = (platform:hostname)
          
          set edit:prompt = {
            styled (tilde-abbr $pwd) blue
            styled "\nλ " '#ebbcba'
          }

          var last-status = ""

          set edit:after-command = [$@edit:after-command {|m|
            set last-status = ""
            var err = $m[error]
            if (not-eq $err $nil) {
              var reason = $err[reason]
              if (has-key $reason exit-status) {
                set last-status = $reason[exit-status]
              } else {
                set last-status = 'X'
              }
            }
          }]

          set edit:rprompt = {
            if (not-eq $last-status "") {
              styled $last-status' ' red
            }
            str:split "" (date '+%d/%m/%y %H:%M:%S') | each {|c|
              if (has-value ['/' ':'] $c) {
                styled $c green
              } else {
                styled $c '#c4a7e7'
              }
            }
            put ' '
            styled (put $user) green
            styled '@' '#c4a7e7'
            styled (put $host) '#ebbcba'
            put ' '
          }
        }

        prompts
      '';

        
      programs.alacritty = {
        enable = true;
        theme = "rose_pine";
        settings = {
          window = {
            decorations = "Buttonless";
            opacity = if linux then lib.mkForce 0.85 else lib.mkForce 0.95;
          };
          font = {
            size = 14.0;
            normal = {
              family = "Lilex";
            };
          };
          mouse.hide_when_typing = true;
        };
      };
    };
}
