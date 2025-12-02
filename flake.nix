{
  description = "Zig UEFI bootloader";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        zig  = pkgs.zig;
      in
      rec {
        devShells.default = pkgs.mkShell {
          packages = [
            zig
            pkgs.qemu
            pkgs.OVMF
            pkgs.dosfstools
            pkgs.mtools
          ];
        };

        # bootloader package: creates the bootloader and moves it into the temp dir
        packages.bootloader = pkgs.stdenv.mkDerivation {
          pname = "ursa-bootloader";
          version = "0.1.0";
          src = ./.;

          nativeBuildInputs = [ zig ];

          buildPhase = ''
            set -eux

            export ZIG_GLOBAL_CACHE_DIR="$TMPDIR/zig-global-cache"
            export ZIG_LOCAL_CACHE_DIR="$TMPDIR/zig-local-cache"
            mkdir -p "$ZIG_GLOBAL_CACHE_DIR" "$ZIG_LOCAL_CACHE_DIR"


            zig build
            mkdir -p $TMPDIR/out/EFI/BOOT
            cp zig-out/bin/zigboot.efi $TMPDIR/out/EFI/BOOT/BOOTX64.EFI
          '';

          installPhase = ''
            set -eux
            mkdir -p $out
            cp -r $TMPDIR/out/* $out/
          '';
        };

        # disk image package: make image with FAT32 and add BOOTX64.EFI and KERNEL.BIN(just a text file for now)
        packages.disk-image = pkgs.runCommand "ursa-uefi-img" {
          buildInputs = [ pkgs.qemu pkgs.dosfstools pkgs.mtools ];
          bootloader = packages.bootloader;
        } ''
          set -eux

          mkdir -p $out
          img="$out/uefi.img"

          ${pkgs.qemu}/bin/qemu-img create -f raw "$img" 64M
          ${pkgs.dosfstools}/bin/mkfs.fat -F 32 "$img"

          ${pkgs.mtools}/bin/mmd -i "$img" ::/EFI
          ${pkgs.mtools}/bin/mmd -i "$img" ::/EFI/BOOT
          ${pkgs.mtools}/bin/mmd -i "$img" ::/EFI/URSA

          ${pkgs.mtools}/bin/mcopy -i "$img" \
            ${packages.bootloader}/EFI/BOOT/BOOTX64.EFI ::/EFI/BOOT/BOOTX64.EFI

          echo "hello!" > KERNEL.BIN
          ${pkgs.mtools}/bin/mcopy -i "$img" KERNEL.BIN ::/EFI/URSA/KERNEL.BIN
        '';

        # app: copy image to /tmp and boot with QEMU and OVMF
        apps.ursa = {
          type = "app";
          program =
            let
              runner = pkgs.writeShellScriptBin "ursa-run" ''
                set -e

                img_src="${packages.disk-image}/uefi.img"
                img="$(mktemp -p /tmp ursa-uefi.XXXXXX.img)"
                cp "$img_src" "$img"

                # NOTE: may need to change the paths in the future when redoing the lock
                code="${pkgs.OVMF.fd}/FV/OVMF_CODE.fd"
                vars_src="${pkgs.OVMF.fd}/FV/OVMF_VARS.fd"
                vars="$(mktemp -p /tmp OVMF_VARS.XXXXXX.fd)"
                cp "$vars_src" "$vars"

                # removing tmp files
                cleanup() {
                  rm -f "$img" "$vars"
                }

                trap cleanup EXIT

                exec ${pkgs.qemu}/bin/qemu-system-x86_64 \
                  -machine q35 \
                  -drive if=pflash,format=raw,readonly=on,file="$code" \
                  -drive if=pflash,format=raw,file="$vars" \
                  -drive file="$img",format=raw,if=ide
              '';
            in
            "${runner}/bin/ursa-run";
        };
      });
}
