#! /bin/bash

mkdir mnt 

truncate -s 64M uefi.img

cp /usr/share/OVMF/x64/OVMF_VARS.4m.fd ./mnt/OVMF_VARS.4m.fd

mkfs.vfat -F 32 uefi.img || exit 0

sudo mount uefi.img mnt

sudo mkdir -p mnt/uefi/EFI/{BOOT,URSA}
sudo touch mnt/uefi/EFI/URSA/KERNEL.BIN
echo "hello!" | sudo tee mnt/uefi/EFI/URSA/KERNEL.BIN
