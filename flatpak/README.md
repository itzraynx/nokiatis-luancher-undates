# Flathub / App Store submission — Nokiatis Launcher

This folder contains everything needed to publish the **Nokiatis Launcher**
(closed-source) on **Flathub** — the app store that appears inside
**KDE Discover**, GNOME Software and Pamac on CachyOS, Arch, Ubuntu, Fedora…

Flathub **allows closed-source apps**: this manifest uses `extra-data`, so
Flathub never hosts, rebuilds or needs access to the launcher's source code.
The official AppImage is downloaded from this repository's GitHub Releases at
install time and its SHA-256 is verified automatically.

| File | Purpose |
|---|---|
| `io.github.itzraynx.NokiatisLauncher.yml` | flatpak-builder manifest (extra-data + auto-update checker) |
| `io.github.itzraynx.NokiatisLauncher.metainfo.xml` | AppStream store description (name, description, releases) |
| `io.github.itzraynx.NokiatisLauncher.desktop` | Menu entry (incl. Modrinth modpack support) |
| `nokiatis-launcher.sh` | Wrapper that runs the AppImage inside the sandbox |
| `icon.png` | Launcher icon (extracted from the official build) |
| `flathub.json` | Flathub build config (x86_64-only, matching the Linux build) |
| `screenshots/` | Real screenshots of the app — **you must add these before submitting** |

## ✅ What users will run (after acceptance)

```bash
flatpak install flathub io.github.itzraynx.NokiatisLauncher
```

…or just search for **“Nokiatis Launcher”** in KDE Discover / GNOME Software.

## 📋 Submission checklist

1. ✅ **Screenshots added** — 6 real screenshots in `flatpak/screenshots/`
   (home, discover modpacks, create instance, add account, self-host servers,
   screenshots view). The Settings screenshot was skipped because it shows a
   Windows build number in the app footer — a Linux one can replace it later.
2. **Create a Flathub account** — go to <https://flathub.org> → *Log in* →
   sign in with your GitHub account (`itzraynx`).
3. **Open the submission PR** — fork <https://github.com/flathub/flathub>,
   copy the 6 files from this folder into the fork's root and open a PR titled
   **“Add io.github.itzraynx.NokiatisLauncher”**. (This step is done
   automatically with the developer's GitHub token — see the PR link below.)
4. **Wait for review** — Flathub's bot performs a test build and a human
   reviews the PR. Fix any comments it posts.
5. **Verify your app ID** — after the PR is merged, open
   <https://flathub.org/verification> and verify `io.github.itzraynx…`
   by proving you control the GitHub account `itzraynx`. Until verified, the
   store page shows an “unverified” badge.
6. **Done!** The launcher now appears in KDE Discover and every other
   Flatpak store on every distro.

## 🔄 How updates work (automatic)

The manifest contains `x-checker-data` pointing at `latest.json` in this
repository. Whenever you publish a new launcher release, Flathub's
`flatpak-external-data-checker` notices the new version/URL/SHA-256 in
`latest.json` and **opens an update PR on Flathub automatically** — no manual
work per release.

When you bump the version, also add a `<release>` entry in
`io.github.itzraynx.NokiatisLauncher.metainfo.xml`.

## 🛠 Local test build (optional)

On a Linux machine with `flatpak-builder` installed:

```bash
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install flathub org.gnome.Platform//51 org.gnome.Sdk//51
flatpak-builder --user --install --force-clean build io.github.itzraynx.NokiatisLauncher.yml
flatpak run io.github.itzraynx.NokiatisLauncher
```
