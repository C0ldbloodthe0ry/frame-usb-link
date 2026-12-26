# Frame USB Link

Connect a **Steam Frame** to a **Steam Deck, Steam Machine or Linux PC** with one USB-C cable: a private
network between the two, for SSH, copying files or streaming. No Tailscale, router or shared Wi-Fi is needed.
A **USB Link** switch in the Frame's app menu turns the link on when you need it and off when you don't.

Valve hides this link behind Developer Mode. With Developer Mode on, SteamOS on the Frame presents its USB-C
port as a network adapter (CDC NCM) and gives the computer an address from its own small DHCP server. Frame
USB Link adds the switch, keeps the link awake on the computer, and walks you through SSH setup.

Measured with a Legion Go S on CachyOS: about 2 ms ping and 200 to 325 Mbit/s (25 to 40 MB/s). The Frame's
port is USB 2.0, so that is close to the ceiling.

## Quick install (one line each)

First turn on **Developer Mode** on the Frame (**Settings > System**). Then paste one line into a terminal on each
device and press Enter.

**On the Steam Frame**, in a terminal (Konsole) on its desktop:

```sh
curl -fsSL https://raw.githubusercontent.com/C0ldbloodthe0ry/frame-usb-link/main/get-frame.sh | bash
```

**On the Steam Deck (Desktop Mode), Steam Machine or Linux PC**, in a terminal (Konsole):

```sh
curl -fsSL https://raw.githubusercontent.com/C0ldbloodthe0ry/frame-usb-link/main/get-host.sh | bash
```

Each line downloads the latest release, checks it against its checksum, and installs it. It asks for your password
once, and helps you set one if you have none yet (common on a Steam Deck). **To update or uninstall, run the same line
again**: it sees that Frame USB Link is installed and offers **1) Update, 2) Uninstall, 3) Cancel**.

**SteamOS updates:** they clear `/etc`, where the system part lives. Since 1.1.2 it is on SteamOS's keep list, so it stays.
With 1.1.1 or older, run the line once more after a SteamOS update.

The manual steps below do the same thing, if you prefer to download the release yourself.

## The switch on the Frame

Open **USB Link** from the Frame's app menu and pick a mode:

| Mode | What it does |
|---|---|
| **On** | On until the next reboot, then back to your saved mode |
| **Always on** | On, also after reboots (SteamOS's normal Developer Mode behaviour) |
| **Off** | The USB-C port only charges: no USB network and no USB debugging. Stays off, also after reboots, until you pick On |
| **Start or stop SSH** | Starts the SSH server until the next reboot, so the computer can log in over the cable |

| | |
|---|---|
| ![Off](docs/screenshots/1-off.png) | ![Always on](docs/screenshots/2-always-on.png) |
| ![On until reboot](docs/screenshots/3-on-until-reboot.png) | ![Developer Mode off](docs/screenshots/4-developer-mode-off.png) |

The menu opens with the mode that is in effect now already selected, and the SSH line says whether SSH is running.

The same from the Frame's terminal: `frame-usb-link on | off | always | status | ssh on|off` (`-h` for help).

## Install on the Frame

1. On the Frame: **Settings > System > Developer Mode** on.
2. Download the release and open a terminal (Konsole) on the Frame's desktop:
   ```sh
   tar -xzf frame-usb-link-1.1.2.tar.gz
   cd frame-usb-link-1.1.2
   bash frame/install.sh
   ```
   It asks for your password once. If your `steamos` user has no password yet, it helps you set one first.
   It then asks for the starting mode (Off or Always on).

What it changes: two root-owned files, `/etc/frame-usb-link/frame-usb-link-root` (a small helper that takes
only `block`, `allow`, `ssh-start`, `ssh-stop` and `status`) and `/etc/sudoers.d/zz-frame-usb-link` (lets the
wheel group run that one helper without a password). Everything else goes in your home folder. Nothing touches
`/usr` or the boot path. **Off** is held in memory (`/run`), so a reboot always clears it, and a user service
re-applies your saved mode after boot.

Uninstall: `bash frame/install.sh --uninstall`.

## Set up the computer

On the Steam Deck (Desktop Mode), Steam Machine or Linux PC, in a terminal:

```sh
bash host/frame-usb-link-host setup
```

The guided setup:
1. checks that the computer's kernel has the USB network driver (`cdc_ncm`; every recent Linux has it),
2. adds one udev rule (asks for your password once) so Linux never puts the Frame's USB link to sleep,
3. installs itself to `~/.local/bin` with a **Steam Frame USB Link** menu entry,
4. tells you what to do on the Frame and waits for the cable,
5. optionally sets up SSH logins to the Frame.

Afterwards:

```sh
frame-usb-link-host status                               # connected? address, ping
frame-usb-link-host ssh                                  # log in to the Frame
scp FILE steamos@$(frame-usb-link-host ip):~/Downloads/  # copy a file to the Frame
```

On Windows the Frame shows up as an unknown "CDC NCM" device. Pick Microsoft's **UsbNcm Host Device** driver for
it in Device Manager. The rest of this guide is for Linux.

## If the link drops

Unplug the cable from the Frame and plug it back in. That restarts the Frame's side. If it keeps dropping, run
`frame-usb-link-host setup` again on the computer to check that the power-saving rule is in place.

## License

PolyForm Noncommercial 1.0.0, see LICENSE. Valve Corporation also has an
additional permission to use this in its products, see LICENSE-VALVE.md.

Contributions are accepted under both the PolyForm Noncommercial license
and the Valve permission in LICENSE-VALVE.md.
