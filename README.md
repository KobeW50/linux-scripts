# Info

This repository contains my Linux scripts that are good enough for general use by others. The scripts in this README are arranged top-to-bottom from complex (high potential value) to very simple (you could easily write these on your own). Also check out my [Nemo actions repository](https://github.com/KobeW50/nemo-actions).

**Note that AI did help me create some of these scripts. However, I am always skeptical and carefully review AI output. Use at your own risk.**

Please open an issue if you found bugs, have questions, or want to contribute. Thanks :)
___

# Scripts

### [30-manage-tailscale.sh](/30-manage-tailscale.sh)

This script is useful if you want to disable Tailscale when you connect to certain networks (ie: your home Wi-Fi) and enable Tailscale when connected to any other network. It can easily be modified to perform any command unrelated to Tailscale when these conditions occur.

The script should be stored in `/etc/NetworkManager/dispatcher.d/`. It is invoked by [NetworkManager-dispatcher](https://networkmanager.dev/docs/api/latest/NetworkManager-dispatcher.html), which is a daemon that runs scripts in the directory when there are certain changes to the network connection. I suggest that you read more about NetworkManager-dispatcher on the [Arch Wiki](https://wiki.archlinux.org/title/NetworkManager#Network_services_with_NetworkManager_dispatcher), especially if you plan to modify the script so that it functions beyond its intended use.

According to the NetworkManager-dispatcher documentation linked above, the script runs as root, should be owned by root, should be executable, and must not be writable by groups or others.

**Using the script:**
``` shell
# The script depends on the following commands: ip, awk, grep, and tailscale

# You will need to modify the script in a text editor to specify the SSID/name of the Wi-Fi network.
# Read the comments in the script for more details about changes you may want to make.

# Enable the NetworkManager-dispatcher daemon
sudo systemctl enable NetworkManager-dispatcher.service

# Make root the owner of the script
sudo chown root:root 30-manage-tailscale.sh

# Give root write privileges and everyone else read and execute privileges
sudo chmod 755 30-manage-tailscale.sh

# Move script to correct directory
sudo mv 30-manage-tailscale.sh /etc/NetworkManager/dispatcher.d/
```


### [power-profiles.sh](/power-profiles.sh)

This script dynamically sets the power-profiles-daemon mode depending on whether the device is charging and its current battery percentage. It runs in the background and periodically checks if the charging/discharging state and battery percentage have changed, and it stops running if you manually change the power-profiles-daemon mode. The script's default behavior can easily be changed by modifying variables at the beginning of the script.

**Default behavior**:
- `balanced` mode is used while discharging until the battery falls under 30%, at which point `power-saver` mode is used
- `performance` mode is used while charging, unless the device doesn't support `performance` mode or if the battery is below 5%

If you use Cinnamon, consider using [this applet](https://cinnamon-spices.linuxmint.com/applets/view/447) instead.

**Using the script:**
``` shell
# The script depends on the following commands: powerprofilesctl, upower, grep, and awk

# Read the comments in the script for more details about changes you may want to make.

# Start power-profiles-daemon
sudo systemctl enable --now power-profiles-daemon.service

# Make the script executable
chmod +x power-profiles.sh

# Make the script run on startup. This is beyond the scope of this guide.
# If you need help, open an issue in this repository or see https://wiki.archlinux.org/title/Autostarting
```


### [toggle-vm.sh](/toggle-vm.sh)

This script toggles a QEMU-based virtual machine on and off using virsh (ie: the libvirt command-line utility). When toggling on, it opens the virtual machine in virt-manager.

**Using the script:**
``` shell
# You will need to modify the script in a text editor to specify the name of the virtual machine that it should toggle.

# Make the script executable
chmod +x toggle-vm.sh
```
