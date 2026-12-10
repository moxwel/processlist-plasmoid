# Process List Plasmoid

A KDE Plasma 6 widget that shows CPU, RAM, GPU or VRAM usage with a list of the processes using the most of it.

> This is a learning project to help me learn more about KDE Plasma development, so I welcome any feedback or suggestions.

## Screenshots

### Usage

![Usage](docs/usage1.gif)

<p>
  <img src="docs/usage_cpu.png" alt="CPU widget" width="49%">
  <img src="docs/usage_ram.png" alt="RAM widget" width="49%">
</p>

### Settings

<p>
  <img src="docs/config1.png" alt="Settings1" width="49%">
  <img src="docs/config2.png" alt="Settings2" width="49%">
</p>

## Install

### KDE Store / Plasma Add-ons / OpenDesktop.org

Search for **"Process List"** in *Add or Manage Widgets...* > *Get New* > *Download New Plasma Widgets...*.

Or download [Process List - CPU](https://www.opendesktop.org/p/2379678) and [Process List - RAM](https://www.opendesktop.org/p/2379679) from KDE Store/OpenDesktop.org.

### GitHub Releases

Download the [latest release](https://github.com/moxwel/processlist-plasmoid/releases/latest).

Install the `.plasmoid` files from *Add or Manage Widgets...* > *Get New* > *Install Widget From Local File...*.

Restart plasmashell or log out and back in if it does not appear immediately.

### Manual

```sh
./install.sh
```

Then right-click your panel > *Add or Manage Widgets...* > search for **Process List** and drag the widgets onto the panel or the desktop.

Re-run `./install.sh` after editing any file; it rebuilds the widgets, upgrades them and reloads plasmashell in one step.

To uninstall the widgets:

```sh
./install.sh remove
```

## Build

```sh
./build.sh
```

Writes each widget into their respective folders. Install either from *Add or Manage Widgets...* > *Get New* > *Install Widget From Local File...*.

> [!TIP]
> Bump `Version` in `metadata.json` before each release, otherwise Plasma does not offer the update.

## Usage

Click the widget to open the list. The header shows the total resource usage, the update interval and the memory in use. It can open KDE System Monitor, pause the list, refresh, and keep the popup open.

Each row shows the process name, its command (hover to read all of it), its PID and its usage. The stop button ends the process, but only if it already existed when the list was taken, so a PID reused by a new process is spared.

In a panel the list only updates while the popup is open; the rest of the time the widget reads just the total usage. On the desktop the list is always on screen.

## Settings

- **Icon**: the icon shown in the panel, with a button to go back to the default one.
- **Update interval**: seconds between samples, 3 by default.
- **Processes count**: how many processes the list shows, from 1 to 10, 5 by default.
- **Display**: what the panel shows: icon only, percentage only, icon and percentage, or text and percentage. With "Icon only" the widget stops polling until it is opened.
- **Show system processes**: also list processes owned by other users. Off by default.
- **Ask before stopping a process**: on by default.

## Requirements

- Plasma 6
- `kpackagetool6` (ships with KDE Frameworks 6)
- `ksystemstats` and `libksysguard` (ship with Plasma), which give the widget the same usage figures and process list that KDE System Monitor shows
- for the GPU and VRAM widgets, a GPU that KDE System Monitor can read.
- `gettext` to compile translations in `translate/` (`install.sh`, `build.sh`)
- `zip` (`install.sh`, `build.sh`)
- `plasma-systemmonitor` for the *Open System Monitor* button (optional)

### Tested environment

The widgets were developed and tested on this setup:

- Fedora Linux 45 (KDE Plasma Desktop Edition), Wayland session
- Plasma 6.8.3, with `ksystemstats` and `libksysguard` 6.8.3
- KDE Frameworks 6.32 and Qt 6.11.2
- Linux kernel 7.3.4
- AMD Ryzen 7 9700X
- AMD Radeon RX 7600 (Navi 33, 8 GB of VRAM) with `amdgpu` driver

## AI usage disclosure

I want to provide transparency and honesty about the use of AI in this project.

This project has been developed with the assistance of AI tools. AI was used to generate code snippets and documentation.

**ALL AI-generated content** has been **manually reviewed** and **edited by me (moxwel)**, to ensure code accuracy, readability, and quality with my personal standard coding practices.

## Contributing

Fork the repo, branch from `develop` and open a PR against `develop` of this repository. Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/#examples) with descriptive messages. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
