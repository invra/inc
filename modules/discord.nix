{
  inputs,
  ...
}:
{
  nixpkgs.allowedUnfreePackages = [
    "discord-phoenix-unwrapped"
    "discord-phoenix-payload"
    "discord-phoenix-icons"
    "discord-phoenix"
    "insert-dylib"
  ];
  flake.modules.homeManager.base =
    { pkgs, lib, ... }:
    {
      imports = [
        inputs.nixcord.homeModules.nixcord
      ];

      programs.nixcord = {
        enable = true;    
        discord.phoenix.enable = true; 
      };
    };
}
