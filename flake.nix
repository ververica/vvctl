{
  description = "vvctl - Ververica Platform CLI";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    let
      version = "2026.12.1"; # Updated by workflow

      # One release tarball per system. The release workflow rewrites each sha256; an empty one
      # means that release has no tarball for the system, and the system is left out below.
      targets = {
        x86_64-linux = { triple = "x86_64-unknown-linux-gnu"; sha256 = "11f0b9f7f52854a5200982a6d4b40d16e3629bb801be0cf3869cb1eb96de8dcf"; };
        aarch64-linux = { triple = "aarch64-unknown-linux-gnu"; sha256 = "9d49cb0e44b29e1f0b586d972dcdcd9473c236402f4eb83977b73f985203ba93"; };
      };

      published = nixpkgs.lib.filterAttrs (_: t: t.sha256 != "") targets;
    in
    flake-utils.lib.eachSystem (builtins.attrNames published) (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        target = published.${system};
      in
      {
        packages.default = pkgs.stdenv.mkDerivation {
          pname = "vvctl";
          inherit version;

          # The release binary expects an FHS loader and system libraries; autoPatchelfHook
          # rewrites its interpreter and RPATH to point into the Nix store instead. x86_64 links
          # OpenSSL 3 (libssl.so.3) — openssl_3_5 pins that soname; aarch64 vendors OpenSSL so it
          # gets no OpenSSL RPATH entry.
          nativeBuildInputs = [ pkgs.autoPatchelfHook ];
          buildInputs = [ pkgs.openssl_3_5 pkgs.stdenv.cc.cc.lib ];

          src = pkgs.fetchurl {
            url = "https://github.com/ververica/vvctl/releases/download/${version}/vvctl-${version}-${target.triple}.tar.gz";
            sha256 = target.sha256;
          };

          sourceRoot = "vvctl-${version}-${target.triple}";

          installPhase = ''
            runHook preInstall
            install -D vvctl $out/bin/vvctl
            runHook postInstall
          '';

          meta = with pkgs.lib; {
            description = "Ververica Platform CLI";
            homepage = "https://github.com/ververica/vvctl";
            license = licenses.asl20;
            maintainers = [ ];
            platforms = builtins.attrNames published;
            mainProgram = "vvctl";
          };
        };
      });
}
