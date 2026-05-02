#!/bin/bash

# Exit on error
set -e

echo "Starting Arch Linux Installation on /dev/nvme0n1..."

# 1. Wipe and Partition Disk
# Using sgdisk for non-interactive partitioning
sgdisk --zap-all /dev/nvme0n1
sgdisk -n 1:0:+1G -t 1:ef00 /dev/nvme0n1     # EFI
sgdisk -n 2:0:+8G -t 2:8200 /dev/nvme0n1     # Swap
sgdisk -n 3:0:0    -t 3:8300 /dev/nvme0n1    # Root

# 2. Format Partitions
mkfs.fat -F 32 /dev/nvme0n1p1
mkswap /dev/nvme0n1p2
swapon /dev/nvme0n1p2
mkfs.ext4 /dev/nvme0n1p3

# 3. Mount and Pacstrap
mount /dev/nvme0n1p3 /mnt
mount --mkdir /dev/nvme0n1p1 /mnt/boot
pacstrap -K /mnt base linux linux-firmware intel-ucode grub efibootmgr networkmanager git base-devel

# 4. Generate fstab
genfstab -U /mnt >> /mnt/etc/fstab

# 5. Chroot Configuration
arch-chroot /mnt /bin/bash <<EOF
# Timezone
ln -sf /usr/share/zoneinfo/Asia/Karachi /etc/localtime
hwclock --systohc

# Localization
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Network Configuration
echo "BOX" > /etc/hostname
cat <<EOT >> /etc/hosts
127.0.0.1   localhost
::1         localhost
127.0.1.1   BOX.localdomain BOX
EOT

# Root Password
echo "Set Root Password:"
passwd

# User Management
useradd -m -G wheel shard
echo "Set Password for 'shard':"
passwd shard

# Enable Sudo for wheel group
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# Bootloader
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg

# Enable Services
systemctl enable NetworkManager
EOF

# 6. Cleanup
umount -R /mnt
echo "Installation complete. You can now reboot."
