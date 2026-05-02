#!/bin/bash

# Exit on any error
set -e

echo "--- Starting Partitioning on /dev/nvme0n1 ---"
# wipe existing partition table (DANGER: destroys data)
sgdisk --zap-all /dev/nvme0n1

# 1. Create partitions: 
# -n [part_num]:[start]:[end]
# 512M EFI (EF00), 8G Swap (8200), Remaining Root (8300)
sgdisk -n 1:0:+512M -t 1:ef00 /dev/nvme0n1
sgdisk -n 2:0:+8G   -t 2:8200 /dev/nvme0n1
sgdisk -n 3:0:0     -t 3:8300 /dev/nvme0n1

echo "--- Formatting Partitions ---"
mkfs.fat -F32 /dev/nvme0n1p1
mkswap /dev/nvme0n1p2
swapon /dev/nvme0n1p2
mkfs.ext4 /dev/nvme0n1p3

echo "--- Mounting ---"
mount /dev/nvme0n1p3 /mnt
mkdir -p /mnt/boot
mount /dev/nvme0n1p1 /mnt/boot

echo "--- Pacstrap ---"
pacstrap -K /mnt base linux linux-firmware neovim sudo grub efibootmgr intel-ucode networkmanager

echo "--- Generating Fstab ---"
genfstab -U /mnt >> /mnt/etc/fstab

echo "--- Configuring System (Chroot) ---"
arch-chroot /mnt /bin/bash <<EOF
# Timezone
ln -sf /usr/share/zoneinfo/Asia/Karachi /etc/localtime
hwclock --systohc

# Locale
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Network
echo "BOX" > /etc/hostname
cat <<HOSTS > /etc/hosts
127.0.0.1   localhost
::1         localhost
127.0.1.1   BOX.localdomain BOX
HOSTS

# Bootloader
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg

# Enable Services
systemctl enable NetworkManager
EOF

echo "--- Unmounting ---"
umount -R /mnt

echo "Finished! Type 'reboot' to start your new Arch system."