# Nokiatis Launcher — Update Channel

Public update channel for the **Nokiatis Launcher** — a sleek Minecraft launcher with its own identity.

**This repository contains no source code.** It only hosts:

| File | Purpose |
|---|---|
| `install.sh` | One-command Linux installer (CachyOS, Arch, Ubuntu, Fedora, openSUSE, …) |
| `latest.json` | Release manifest — current version, download URLs and SHA-256 checksums for every build |
| `policy.json` | Force-update policy (kill switch + minimum forced version) |
| `flatpak/` | Flathub / KDE Discover app-store submission package (closed-source friendly, no source code included) |

Update artifacts are signed with minisign (Tauri updater). Launchers verify signatures against the public key embedded at build time.

- This channel is public, so every player can receive updates.

---

## 🚀 Install on Linux — one simple command

```bash
curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash
```

That's it! The script detects your distro, downloads the official release, verifies its SHA-256 checksum and installs the launcher — **nothing is ever built or compiled**.

### What it does on each distro

| Your distro | What gets installed |
|---|---|
| **CachyOS** | Ready-to-run portable AppImage + menu entry + `nokiatis-launcher` command |
| Arch / Manjaro / EndeavourOS / Garuda / Artix | Same as CachyOS |
| Ubuntu / Debian / Linux Mint / Pop!_OS / Kali | Official `.deb` package |
| Fedora / RHEL / Rocky / Alma / Nobara | Official `.rpm` package |
| openSUSE / SLES | Official `.rpm` package |
| Any other x86_64 distro | Portable AppImage (works everywhere) |

Good to know:

- **x86_64 Linux only** for now (ARM Linux builds are not available yet).
- **CachyOS / Arch users:** the AppImage install is 100% user-level — **no sudo, no AUR, no building**. If `libfuse2` is missing it is installed automatically (or the launcher falls back to extract-and-run mode, so it works either way).
- `.deb` / `.rpm` installs need `sudo`; without sudo the script automatically falls back to the user-level AppImage.
- The script also installs the **“Nokiatis Launcher”** entry in your app menu (with Modrinth modpack support) and the `nokiatis-launcher` terminal command.

### Run it

- From your app menu: **Nokiatis Launcher**
- From a terminal: `nokiatis-launcher`

### Choose the install method yourself (optional)

```bash
curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash -s -- --appimage   # portable, user-level
curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash -s -- --deb        # .deb package
curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash -s -- --rpm        # .rpm package
```

### Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash -s -- --uninstall
```

---

## 🛒 App stores (KDE Discover, GNOME Software)

The launcher is being submitted to **Flathub** — the app store that appears
inside **KDE Discover** on CachyOS and most Linux distros. Flathub supports
closed-source apps: it only downloads the official verified build at install
time (no source code is shared). The full submission package lives in
[`flatpak/`](./flatpak/).

Once accepted, users install it with:

```bash
flatpak install flathub io.github.itzraynx.NokiatisLauncher
```

…or simply search for **“Nokiatis Launcher”** in Discover. Updates are
published to the store automatically from `latest.json`.

---

## 🛠 Troubleshooting

- **The launcher appears in the app menu but does not open / “not responding”
  (CachyOS, Arch, NVIDIA GPUs):** two known causes are handled automatically by
  the `nokiatis-launcher` command: the NVIDIA/WebKitGTK startup freeze and
  missing FUSE/libfuse2 support (the app is extracted once and run directly,
  so it starts without FUSE at all). **Re-run the one-line installer** to get
  the fixed launcher. If anything still fails, check the log at
  `~/.local/share/nokiatis-launcher/launcher.log` and share its contents.
- **`.deb` install fails on Ubuntu/Debian** (e.g. `libwebkit2gtk-4.1-0` cannot be installed on your system): the installer **verifies the installation** and, if the package did not really install, automatically falls back to the portable AppImage — which bundles all required libraries and works user-level without sudo. You can also force it up front:

  ```bash
  curl -fsSL https://raw.githubusercontent.com/itzraynx/nokiatis-luancher-undates/main/install.sh | bash -s -- --appimage
  ```
- **`libEGL.so.1: cannot open shared object file` when starting:** the launcher is a graphical app — it needs a desktop session with GPU/EGL drivers. It will not run on a headless server (e.g. a cloud VM without a GUI). This is unrelated to the installer.
- **`nokiatis-launcher: command not found` after install:** open a new terminal (or log out and back in) so `~/.local/bin` is on your `PATH`.

---

## 📦 Manual download

All builds live on the [Releases page](https://github.com/itzraynx/nokiatis-luancher-undates/releases).

| Linux build | File |
|---|---|
| Portable (any distro) | `Nokiatis.Launcher_<version>_amd64.AppImage` |
| Debian / Ubuntu | `Nokiatis.Launcher_<version>_amd64.deb` |
| Fedora / openSUSE | `Nokiatis.Launcher-<version>-1.x86_64.rpm` |

SHA-256 checksums for every file are listed in [`latest.json`](./latest.json) — the installer verifies them automatically.

## 🔄 Updates

The launcher updates itself through this channel (`latest.json` + `policy.json`). The force-update policy in `policy.json` can require every launcher below a minimum version to update before use.
