#! /bin/bash

zig build || exit 1

sudo mount -o loop uefi.img mnt/uefi || exit 1
sudo mkdir -p mnt/uefi/EFI/BOOT/ || exit 1
sudo cp zig-out/bin/zigboot.efi mnt/uefi/EFI/BOOT/BOOTX64.EFI || exit 1

sudo umount mnt/uefi || exit 1

qemu-system-x86_64 \
  -machine q35 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/x64/OVMF_CODE.4m.fd \
  -drive if=pflash,format=raw,file=mnt/OVMF_VARS.4m.fd \
  -drive format=raw,file=uefi.img,if=ide

