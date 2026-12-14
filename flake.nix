{
  description = "OpenChamber with its bundled OpenCode CLI for x86_64-linux";

  inputs.upstream.url = "github:openchamber/openchamber/v2.10.0";

  outputs = { self, upstream, ... }:
    let
      system = "x86_64-linux";
      pkgs = upstream.inputs.nixpkgs.legacyPackages.${system};
      openchamber = pkgs.callPackage ./package.nix {
        upstreamPkg = upstream.packages.${system}.openchamber;
        opencodeCli = upstream.packages.${system}.opencode-cli;
      };
    in
    {
      homeManagerModules.default = import ./home-manager.nix self;
      packages.${system} = {
        inherit openchamber;
        default = openchamber;
      };
    };
}
