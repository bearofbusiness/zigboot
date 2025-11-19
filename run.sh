#! /bin/bash

zig build

sudo mount -o loop uefi.img mnt/uefi
sudo mkdir -p mnt/uefi/EFI/BOOT/
sudo cp zig-out/bin/zigboot.efi mnt/uefi/EFI/BOOT/BOOTX64.EFI
sudo umount mnt/uefi

qemu-system-x86_64 \
  -machine q35 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/x64/OVMF_CODE.4m.fd \
  -drive if=pflash,format=raw,file=mnt/OVMF_VARS.4m.fd \
  -drive format=raw,file=uefi.img,if=ide

