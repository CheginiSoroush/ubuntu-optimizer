<div align="center">
  <a href="https://github.com/CheginiSoroush/ubuntu-optimizer">
    <img src="docs/logo.svg" width="130" alt="Ubuntu Optimizer &amp; Fixer logo" />
  </a>

# Ubuntu Optimizer &amp; Fixer

**One command. A faster, cleaner, healthier Ubuntu.**

The all-in-one optimization, app-management and repair toolkit —
24 friendly menu tools, 60+ CLI options, honest dry-run previews.

[![CI](https://github.com/CheginiSoroush/ubuntu-optimizer/actions/workflows/lint.yml/badge.svg)](https://github.com/CheginiSoroush/ubuntu-optimizer/actions/workflows/lint.yml)
[![Website](https://img.shields.io/website?url=https%3A%2F%2Fcheginisoroush.github.io%2Fubuntu-optimizer&logo=github&label=website)](https://cheginisoroush.github.io/ubuntu-optimizer/)
[![Version](https://img.shields.io/badge/version-v7.18.8-E95420?logo=ubuntu)](CHANGELOG.md)
[![License: MIT](https://img.shields.io/badge/license-MIT-007EC6)](LICENSE)
![ShellCheck](https://img.shields.io/badge/ShellCheck-clean-brightgreen)
![Tests](https://img.shields.io/badge/bats-594%20%2F%20594-brightgreen)
![Bash](https://img.shields.io/badge/made%20with-Bash-4EAA25?logo=gnubash&logoColor=white)
[![XERJ Corpus Hub contributor](https://hub.xerj.org/contributors/CheginiSoroush/badge.svg)](https://hub.xerj.org/contributors/CheginiSoroush)

[English](README.md) · [فارسی](README.fa.md)

</div>

<p align="center">
  <img src="docs/demo.svg" alt="The uo interactive menu" width="620" />
</p>

---

## ✨ What you get

| Area | Capabilities |
|---|---|
| 🌐 **Network** | BBR congestion control · fast DNS (8.8.8.8 / 1.1.1.1) · MTU auto-tuning · full TCP tuning (fastopen, 16 MB buffers) · Wi-Fi power-saving off |
| 💾 **System &amp; memory** | swappiness &amp; vfs_cache_pressure · noatime (applied instantly via remount) · preload · TLP · journal size limit |
| 🔐 **Security** | extended sudo timeout · opt-in polkit rule (local sessions only, clearly warned) |
| 🕐 **Time** | chrony sync with an independent emergency fallback |
| 🛠 **fixnet** | standalone bilingual script that repairs connectivity after a VPN disconnect — restores resolv.conf and *waits* for the network to come back |
| 💿 **Disk** | usage analysis by category + one-command cleanup (apt cache, journal, old kernels, snap revisions, crash reports) · **shareable HTML report** (`--disk-report`, v7.11) — self-contained page with charts + sortable tables, fully offline |
| 📊 **Diagnostics** | ping, DNS, internet-speed tests · read-only system status report · **machine-readable JSON** (`--report --json`, v7.5) for cron & dashboards · **JSONL time-series log** (`--report --json --append --output`, v7.7) |
| ⚙ **Config file** | `~/.config/uo/config.conf` — persist ASSUME_YES / NO_COLOR / NO_LOG / DRY_RUN / DNS_SERVERS / NO_CACHE for cron & shared machines; never sourced, never eval'd — every line is parsed and validated (v7.8) |
| ⚡ **TTL cache** | costly results (connectivity probe, apt list refresh, GitHub release lookups) are cached with an expiry timestamp — repeated runs skip the wait; inspect with `--cache-stats`, wipe with `--cache-clear`, bypass with `--no-cache` (v7.9) |
| ⏰ **Scheduled updates** | `uo --timer-install weekly` puts a real **systemd timer** in place that runs `uo --update -y --no-color` unattended — `Persistent=true` replays missed runs after downtime; user scope (no root) by default, `--timer-system` for servers, and `--timer-notify-only` for a read-only monitor tick that snapshots the JSON report + notifies on trouble (v7.10) |
| 📦 **Install** | deb packages · **smart tar.gz/tgz install** (main-executable detection, architecture check, automatic dependencies) · AppImage |
| 🐙 **GitHub Releases** | install / update / remove apps — automatic architecture-aware asset pick · **SHA-256 checksum verification** when the release ships one (v7.4) · **resilient API layer**: exponential backoff on transport/5xx failures, `Retry-After` honored on 429/503, `X-RateLimit-Reset` respected on 403 — never hammers a closed rate-limit window (v7.12) |
| ⬆ **Self-update** | **automatic at every `uo` startup** (v7.13): a TTL-cached version check offers the newer release first, applies it and re-execs into the fresh code — one banner, one question, never blocking (`--no-update` / `UO_AUTO_UPDATE=0` opt out) · `uo --self-update` for the manual flow: git pull for clones, verified archive + automatic backup for static copies (v7.6) |
| 🥾 **Boot &amp; startup** | boot time analysis with verdict — total, the 10 slowest units, the critical chain, failed units (v7.14) · **XDG autostart manager**: list + enable/disable startup applications — never touches a system file, fully reversible through user overrides (v7.14) |
| 🔍 **Monitor &amp; inspect** | **health snapshot** (`--health`): load, memory verdict, disk, temps, battery, failed units, pending updates (v7.15) · **large-file finder** (`--bigfiles`): the 20 biggest files under any directory (v7.15) · **listening ports** (`--ports`): every listener + owner, all-interface binds flagged ⚠ (v7.15) · **browser cache cleanup** (`--browser-clean`): Chromium/Firefox/thumbnail caches — running browsers skipped, data files untouchable (v7.15) |
| 🧰 **Maintenance &amp; hardware** | **DNS preset switcher** (`--dns`): shecan · 403online · radar · electro (Iranian bypass) · cloudflare · google · quad9 · adguard · auto — one word, three apply mechanisms (NM / systemd-resolved / resolv.conf), `auto` returns to DHCP (v7.16) · **old-kernel cleanup** (`--kernel-clean`): running + newest always protected, exact deb purge plan (v7.16) · **swap manager** (`--swap-on` / `--swap-off` / `--swappiness`): recommended size, marked fstab entry, partitions/zram untouchable (v7.16) |
| 🚀 **fzf launcher + bilingual CLI** | **interactive fzf menu** (`--fzf`): fuzzy-search every action and run the picked one — graceful hint when fzf is absent (v7.17) · **fa/en UI** (`--lang fa|en`, `--lang-show`, `UO_LANG`): Persian menu/banner/messages with English fallback (v7.17) |
| 🧹 **Full removal** | completely remove any app from **any source** (apt / snap / flatpak / tar.gz / manual) — including user data |
| 🔄 **Updates** | apt + snap + flatpak + tar.gz + GitHub in one command, fully automatic with `-y` |
| 🚑 **Recovery** | fix broken packages, reinstall the desktop environment |
| 📜 **Logging** | every action logged, with a clear end-of-run summary |

> 💡 Never memorized a flag in your life? Just run `uo` and pick from the menu.
> Live in the terminal? Every feature is a flag away — `uo --help`.

---

## ⚡ Quick start

```bash
git clone https://github.com/CheginiSoroush/ubuntu-optimizer.git
cd ubuntu-optimizer
./install.sh          # health-check + `uo` command + PATH + bash completion
source ~/.bashrc      # once — new terminals pick it up automatically
```

```bash
uo                    # interactive menu
uo --report           # read-only system report
uo --report --json | jq '.summary'   # same report, machine-readable (v7.5)
uo --report --json --append --output ~/.local/share/ubuntu-optimizer/report-log.jsonl
                      # one JSON line per run → a time-series log for dashboards (v7.7)
uo --config-show      # inspect the effective configuration (v7.8)
uo                    # auto-checks for a new version first (TTL-cached, v7.13)
uo --no-update        # skip that startup check for one run
uo --self-update      # keep the toolkit itself on the latest version (v7.6)
uo --optimize --dry-run -y   # preview everything before changing anything
```

**Requirements:** Ubuntu 20.04+ (other Debian-family distros work too) · Bash 4.3+ · `sudo`.
**Optional:** `jq` (faster GitHub API parsing — works fine without it) · [`GH_TOKEN`](#-optional-github-api-token).

> ⚠️ Run `uo` **without sudo** — it asks for the sudo password itself, only when an operation actually needs it.

<details>
<summary><b>📦 Managing the installation</b> (update / uninstall / health check)</summary>

```bash
./install.sh --check       # file health & install status (CI-friendly exit code)
./install.sh --update      # update from git (if a git repository)
./install.sh --uninstall   # remove shortcut, alias, completion — project files stay
```
</details>

---

## ⚡ Profiles — one flag for the whole scenario

Instead of memorizing steps, pick the situation you are in — the profile runs
a safe, curated subset of the optimizer (plan shown first, reversible with
`uo --undo`):

| Profile | Runs | Deliberately skips |
|---|---|---|
| `laptop` | memory · noatime · TLP · BBR/TCP · Wi-Fi powersave off · journal cap | preload |
| `server` | memory · noatime · journal cap · BBR/TCP · unneeded services off | TLP, Wi-Fi steps, preload |
| `gaming` | memory · BBR/TCP · Wi-Fi powersave off · journal cap | noatime, services, installs |
| `minimal` | memory · journal cap · unneeded services off | everything else — installs nothing |

```bash
uo --profile laptop --dry-run -y   # preview the exact plan first
uo --profile server -y             # apply it hands-free
```

---

## 🌐 Website — live on GitHub Pages

The project ships with a bilingual landing page (فارسی / English) — RTL/LTR aware,
light & dark themes, animated terminal demo — built with Next.js 16 + Tailwind CSS 4
and hosted **for free on GitHub Pages**:

> **🔗 https://cheginisoroush.github.io/ubuntu-optimizer/**

- Source lives in [`website/`](website); every push that touches it is built and
  published automatically by [`.github/workflows/website.yml`](.github/workflows/website.yml)
- One-time setup after creating the repo: **Settings → Pages → Source → GitHub Actions**
- No server, no database, no cost — a pure static export (`output: 'export'`)

Local development & manual builds: [`website/README.md`](website/README.md).

---

## 🖥 The menu — 22 tools, zero memorization

| # | Tool | What it does |
|:--:|---|---|
| 1 | 🌐 Network optimization | BBR, DNS, MTU, TCP tuning, Wi-Fi power management |
| 2 | 💾 System &amp; memory optimization | swappiness, noatime, preload, TLP, journal limit |
| 3 | 🔐 Security &amp; passwords | sudo timeout + polkit settings |
| 4 | 🕐 Time &amp; NTP | sync the system clock |
| 5 | ⚡ Optimization profiles | curated presets: laptop · server · gaming · minimal |
| 6 | 🛠 Create &amp; run fixnet | build the standalone network-repair script |
| 7 | 📊 Network &amp; speed tests | ping, DNS, speed, full network info |
| 8 | 📦 Install packages &amp; apps | deb · tar.gz · GitHub Releases · AppImage |
| 9 | 🧹 Manage &amp; fully remove apps | any app, from any source, incl. user data |
| 10 | 🔄 Update apps | all sources in one go |
| 11 | 🧩 snap &amp; flatpak management | list, install, remove, clean revisions |
| 12 | 🚑 System recovery &amp; rescue | broken packages, desktop reinstall, `--undo` |
| 13 | ☠ Advanced tools *(dangerous)* | clearly separated, explicit warnings |
| 14 | 📜 Activity log | what happened, when |
| 15 | 📊 System status report | read-only health &amp; optimization snapshot |
| 16 | 📊 Disk space analysis | where your gigabytes went |
| 17 | 🧹 Disk cleanup | reclaim them |
| 18 | ⏰ Scheduled updates | systemd timer for unattended `uo --update -y` |
| 19 | 🖥 Disk report (HTML) | shareable charts + sortable tables |
| 20 | 🥾 Boot &amp; startup | boot-time analysis · autostart on/off |
| 21 | 🔍 Monitor &amp; inspect | health · big files · ports · browser caches |
| 22 | 🧰 Maintenance &amp; hardware | DNS presets · old kernels · swap · boot splash status + repair |

---

## ⌨ CLI mode — for scripts and terminal people

| Command | Action |
|---|---|
| `uo --optimize` | all network + system optimizations |
| `uo --network` / `--system` / `--security` / `--time` | just one area |
| `uo --undo` | **reverse everything** the optimizer changed — one command |
| `uo --profile laptop\|server\|gaming\|minimal` | apply a curated preset for the scenario |
| `uo --dry-run` | **preview** commands without executing (with the six above) |
| `uo` (startup) | automatic update check — offer → apply → re-exec into the new code; skippable with `--no-update` / `UO_AUTO_UPDATE=0` (v7.13) |
| `uo --self-update` | update the toolkit itself — git pull or verified archive, with backup & rollback (v7.6) |
| `uo --report` · `--report --json` · `--disk` | status report · JSON report for automation · disk analysis · cleanup |
| `uo --report --json --output FILE [--append]` | write the report into a file — `--append` builds a JSONL time-series log for dashboards (v7.7) |
| `uo --doctor` | health check &amp; repair of all installed/tracked apps |
| `uo --github-install OWNER/REPO [NAME]` | install an app from the latest GitHub release |
| `uo --github-update` · `--github-list` · `--github-remove` | update · list · remove GitHub apps |
| `uo --install-targz FILE [NAME]` | smart install from a .tar.gz (name auto-detected) |
| `uo --cleanup NAME` (`--purge-data`) | fully remove an app — any source |
| `uo --update` · `--update-apt/snap/flatpak/targz` | update everything or one source |
| `uo --list-apps` · `--snap-clean` | inventory apps · clean old snap revisions |
| `uo --fixnet` · `--fixnet-run` · `--test` | create · run fixnet · network tests |
| `uo --git-ssh` · `--git-ssh-status` | GitHub SSH key wizard · status |
| `uo --ssh-server` | installs openssh-server, enables + starts the service now (survives reboots), offers to open UFW when the firewall is active but port 22 is closed (declining leaves the firewall untouched, v7.18.8), then verifies for real and prints the exact `ssh user@ip` connect line — refuses honestly before prompting on containers/WSL1 without systemd (v7.18.7) |
| `uo --ssh-server-status` | read-only SSH server report: installed?, service state, listening port, firewall verdict + connect line |
| `uo --log` · `--log-clear` | show · delete the activity log |
| `uo --config-show` · `--config-example` | inspect the effective config · print an annotated template (v7.8) |
| `uo --config FILE` · `--no-config` | use an alternative config file · ignore configs for one run (v7.8) |
| `uo --cache-stats` · `--cache-clear` | show cache entries + remaining TTL · wipe the cache (v7.9) |
| `uo --no-cache` | bypass the TTL cache for one run (v7.9) |
| `uo --timer-install [PERIOD]` | install + enable the update timer — hourly · daily · weekly (default) · monthly (v7.10) |
| `uo --timer-remove` · `--timer-status` · `--timer-log [N]` | remove it · inspect it · read its journald run log (v7.10) |
| `uo --timer-preview [PERIOD]` | print the unit files an install would write — no systemd needed (v7.10) |
| `uo --timer-system` · `--timer-notify-only` | (with install/preview) system-wide units · read-only monitor mode (v7.10) |
| `uo --disk-report [FILE]` | write the disk analysis as a self-contained HTML report — charts + sortable tables, default `uo-disk-report.html` (v7.11) |
| `uo --boot` | boot time analysis — total + verdict, the 10 slowest units, critical chain, failed units (v7.14) |
| `uo --autostart` · `--autostart-on/off NAME` | list startup applications · enable/disable one — reversible user overrides, system files untouched (v7.14) |
| `uo --health` | one-shot read-only health snapshot — load, memory verdict, disk, temps, battery, failed units, pending updates, uptime (v7.15) |
| `uo --bigfiles [DIR]` | find the 20 biggest files under a directory — size floor `UO_BIGFILES_MIN_MB` (default 100 MB) (v7.15) |
| `uo --ports` | every TCP/UDP listener + owning process — all-interface binds flagged ⚠, ufw hint (v7.15) |
| `uo --browser-clean` | empty Chromium/Firefox/thumbnail caches — running browsers are skipped, data files untouchable (v7.15) |
| `uo --dns [PRESET]` | switch the system DNS with one word — shecan · 403online · radar · electro · cloudflare · google · quad9 · adguard · auto; `--dns-list` shows the read-only table (v7.16) |
| `uo --kernel-list` · `--kernel-clean` | list the installed kernels · purge the old ones (running + newest always protected, keep `UO_KERNEL_KEEP`, default 2) (v7.16) |
| `uo --swap` · `--swap-on [MB]` · `--swap-off` | swap status · create + enable the recommended `/swapfile` (marked fstab entry) · remove it — partitions/zram untouchable (v7.16) |
| `uo --swappiness N` | tune `vm.swappiness` (1–100) through the undo-aware sysctl drop-in (v7.16) |
| `uo --splash` · `--fix-splash` | boot splash status (kernel cmdline, GRUB config, plymouth) · restore the graphical splash: reinstalls a missing `/etc/default/grub` (`--force-confmiss`, hand-written fallback) or re-adds `quiet splash` with a timestamped backup, then `update-grub` — kdump/vendor drop-ins untouched (v7.18) |
| `uo --fix-appimage-sandbox FILE\|APP-NAME` | permanent fix for Electron AppImages that abort with the “SUID sandbox helper … chrome-sandbox … mode 4755” error on Ubuntu 23.10+: installs a per-app AppArmor profile granting user-namespace sandboxing to that binary and loads it into the kernel (sandboxing stays ON — unlike `--no-sandbox`); resolves a bare app name through terminal commands, wrapper scripts, desktop-menu entries and common folders; diagnoses duplicate/stale menu icons; pre-flights AppArmor availability and shows real errors instead of swallowing them; the generated profile now uses the parser-valid `abi <abi/4.0>,` declaration (v7.18.6) |
| `uo --fzf` | interactive fzf launcher over every toolkit action — Enter=run, Esc=cancel; `UO_FZF_BIN` override (v7.17) |
| `uo --lang fa\|en` | persist the UI language; `--lang-show` prints the effective language + its source (v7.17) |
| `uo -y` · `--no-color` · `--no-log` | auto-confirm · plain output · don't log |

### Real-world examples

```bash
uo --optimize                                    # after a fresh Ubuntu install
uo --optimize --dry-run -y                       # paranoid? preview every command first
uo --update -y                                   # update everything, no questions asked
uo --install-targz ~/Downloads/app.tar.gz myapp  # install from an archive
uo --github-install junegunn/fzf                 # install from a GitHub release
uo --cleanup abdownloadmanager --purge-data -y   # remove an app without a trace
uo --doctor                                      # health check & repair of your apps
uo --disk-report ~/disk.html                     # shareable disk analysis (charts)
uo --boot                                        # how long the boot takes — and what slows it down
uo --autostart                                   # what starts with the desktop session
uo --autostart-off update-notifier -y            # stop one app from autostarting
uo --health                                      # load · memory · disk · temps · battery · failed units
uo --bigfiles ~                                  # where did my disk space go? top 20
uo --ports                                       # who is listening — and what is exposed
uo --browser-clean                               # empty browser caches (data files untouched)
uo --dns shecan                                  # switch DNS to the Iranian bypass resolver
uo --dns auto                                    # …and back to DHCP
uo --kernel-clean                                # free /boot: remove the old kernels
uo --fix-splash                                  # boots print a [ OK ] flood? get the splash back
uo --fix-appimage-sandbox ~/Apps/ZCode.AppImage  # Electron app aborts with the SUID/chrome-sandbox error
uo --fix-appimage-sandbox zcode                  # same by name — GUI-only apps resolve via their menu entry
uo --swap-on 4096                                # create a 4 GB swapfile
uo --swappiness 10                               # the desktop sweet spot
```

---

## 🧠 Why it feels smart

<details open>
<summary><b>Smart tar.gz install</b> — click to see the flow</summary>

1. The archive is extracted and the **main executable is detected** (priority: AppImage → name match → single candidate → manual choice) — Electron/JVM helper binaries (`chrome_crashpad_handler`, `jspawnhelper`, …) are automatically skipped
2. The **package architecture is checked** against your system — wrong downloads (e.g. arm64 on x86_64) are caught *before* install
3. **Missing dependencies** are discovered with `readelf` — statically, never by executing the downloaded binary (`ldd` runs its loader) — and installed automatically (v7.18.8)
4. The app lands in `/opt/<name>` with a terminal shortcut and a spec-compliant `.desktop` file
5. It is registered in the **registry** — so updates find it, and removal cleans up every trace

</details>

<details>
<summary><b>Full removal</b> — every source, every trace</summary>

All sources are searched: registry, apt (exact and fuzzy), snap, flatpak, `/opt` directories, desktop files. `/opt` directories owned by a deb package (like Obsidian) are detected, so removal goes through the **right path** (apt). With `--purge-data`, user config/data directories are removed too — base directories like `~/.config` are never offered.

</details>

<details>
<summary><b>Doctor</b> — a health check for everything this tool installed</summary>

`uo --doctor` verifies every tracked app: files exist, binary format and permissions are right, symlinks resolve, the desktop entry is correct (including the terminal wrapper), dependencies still load — and offers to repair what it can.

</details>

---

## 🛡 Safety first

This tool changes system settings — so it is built to be **reversible and honest**:

- 🔍 **Dry-run previews** — `uo --optimize --dry-run` prints *every command* it would run. What you preview is exactly what happens.
- 💾 **Automatic backups** — `/etc/fstab.bak` is created before the noatime edit; sudoers edits go through a separate file validated with `visudo -c -f` and are removed automatically on error.
- ⚠️ **Warnings before risky changes** — disabling avahi-daemon breaks mDNS printing; the polkit rule lowers security; DNS changes drop the connection (**don't run over SSH**) — all stated up front.
- 🧹 **Sanitized names** — app names are sanitized before every operation; sensitive paths (`/`, `/opt`, `$HOME`…) are blocked from removal.
- ✅ **Confirmation by default** — destructive operations always ask (unless `-y`).
- 📖 **Read-only mode** — `--report` and `--disk` never touch anything.

<details>
<summary><b>↩️ Undoing changes</b> — one command, or every file by hand</summary>

**The easy way — v7.2 and later:**

```bash
uo --undo                 # shows the plan, asks for confirmation, then reverses:
                          # drop-in files, fstab backup, disabled services,
                          # DNS / Wi-Fi power management overrides
uo --undo --dry-run -y    # preview the plan first
```

**The manual way (all versions):**

```bash
# Kernel/network parameters (BBR, swappiness, TCP…)
sudo rm /etc/sysctl.d/99-ubuntu-optimizer.conf && sudo sysctl --system

# fstab (noatime) — restore the automatic backup
sudo cp /etc/fstab.bak /etc/fstab

# Journal size limit
sudo rm /etc/systemd/journald.conf.d/99-optimizer.conf

# sudo timeout / polkit rule
sudo rm /etc/sudoers.d/99-optimizer-timeout
sudo rm /etc/polkit-1/rules.d/10-disable-password-timeout.rules

# Re-enable the optional services
sudo systemctl enable --now cups-browsed whoopsie avahi-daemon

# Then reboot (or remount /) for the fstab change.
```

DNS and MTU are per-connection settings (NetworkManager) — change them back in your network settings, or re-run the menu option and pick different values.

</details>

### 📍 Files &amp; paths created or modified

| Path | Purpose |
|---|---|
| `/etc/sysctl.d/99-ubuntu-optimizer.conf` | kernel parameters (BBR, swappiness, …) |
| `/etc/systemd/journald.conf.d/99-optimizer.conf` | journal size limit |
| `/etc/sudoers.d/99-optimizer-timeout` | sudo timeout (120 minutes) |
| `/etc/polkit-1/rules.d/10-disable-password-timeout.rules` | polkit rule (opt-in only) |
| `/opt/<name>` | install location for tar.gz apps |
| `~/.local/share/ubuntu-optimizer/apps.db` | tar.gz app registry |
| `~/.local/share/ubuntu-optimizer/github.db` | GitHub app database |
| `~/.local/state/ubuntu-optimizer/optimizer.log` | activity log |
| `~/fix-network.sh` | fixnet script + `fixnet` shell alias |
| `~/.local/bin/uo` | run shortcut |

---

## 🐙 Optional: GitHub API token

`--github-update` and `--github-install` query the GitHub API, which is rate-limited to
**60 requests/hour per IP** — a limit shared with everyone behind your ISP's NAT.
A personal token raises it to **5,000/hour**:

1. Create a classic read-only token: github.com → Settings → Developer settings →
   Personal access tokens → *Generate new token (classic)* — **no scopes needed**.
2. Add it to your shell:

```bash
echo 'export GH_TOKEN="ghp_your_token"' >> ~/.bashrc
source ~/.bashrc
```

Both `GH_TOKEN` and `GITHUB_TOKEN` are supported. The token is only sent to
`api.github.com` and is never written to the log.

---

## 🌐 Optional: custom DNS servers

The network optimization (`--network`, `--optimize`) sets the DNS to
`8.8.8.8` and `1.1.1.1` by default. If your ISP or region handles those
resolvers poorly, pick your own:

```bash
echo 'export UO_DNS_SERVERS="1.1.1.1 9.9.9.9"' >> ~/.bashrc
source ~/.bashrc
```

- Space-separated **IPv4 addresses** only; an invalid value is refused before
  anything is changed.
- The generated `fixnet` repair script honors it too (its fallback
  `resolv.conf` branch).

---

## ⚙ Optional: config file

Repeated flags belong in a file. Create `~/.config/uo/config.conf` and every
run — interactive or cron — picks your preferences up automatically:

```bash
uo --config-example > ~/.config/uo/config.conf   # start from the annotated template
nano ~/.config/uo/config.conf
uo --config-show                                 # verify what is in effect
uo --timer-install weekly                        # keep the system updated on a schedule
```

```ini
# ~/.config/uo/config.conf — a non-interactive cron machine
ASSUME_YES=1
NO_LOG=0
DRY_RUN=0
DNS_SERVERS="1.1.1.1 9.9.9.9"
NO_CACHE=0
```

- **Supported keys:** `ASSUME_YES`, `NO_COLOR`, `NO_LOG`, `DRY_RUN`,
  `DNS_SERVERS`, `NO_CACHE` — every value is validated; unknown keys and
  malformed lines are reported and skipped, never fatal.
- **Parsing is paranoid by design:** the file is never `source`d or `eval`'d —
  only `KEY=VALUE` lines are read (comments and optional quotes allowed), so a
  config file can never execute a command.
- **Precedence:** built-in defaults < config file < environment
  (`UO_DNS_SERVERS`, `UO_NO_CACHE`) < explicit CLI flags (`-y`, `--dry-run`,
  `--no-color`, `--no-log`, `--no-cache`).
- **Per-run control:** `uo --config FILE` uses an alternative file,
  `--no-config` ignores every config for one run, `--config-show` prints the
  effective configuration with the source of every value.

---

## ⏰ Scheduled updates (systemd timer)

Stop remembering to update — put a systemd timer in place once and let the
tool do it on a schedule (v7.10):

```bash
uo --timer-install weekly            # apply 'uo --update -y --no-color' weekly
uo --timer-install daily             # hourly · daily · weekly · monthly
uo --timer-preview weekly            # inspect the unit files, install nothing
uo --timer-status                    # installed? enabled? next runs?
```

- **No cron syntax, no root:** the default timer lives in
  `~/.config/systemd/user` (user scope). For headless servers use
  `--timer-system` — the units then land in `/etc/systemd/system` via sudo.
- **Missed runs are replayed:** `Persistent=true` catches up after downtime,
  `RandomizedDelaySec=15m` is polite to the mirrors.
- **Monitor mode** (`--timer-notify-only`) never touches the system: on
  schedule it appends a read-only JSON report snapshot to
  `~/.local/share/ubuntu-optimizer/report-log.jsonl` — the same series the
  dashboard Trends tab charts — and notifies you only when something needs
  attention. Perfect for an unattended eye on RAM/disk/services.
- **Full lifecycle:** `--timer-log 100` reads the journal log of past runs,
  `--timer-remove` cleans everything up. Schedule words are whitelisted and
  the unit files are rendered from static templates — nothing you type can
  end up inside a unit.

---

## 🖥 Disk report (HTML)

The terminal analysis is great for a quick look — for heavy folders, share
the whole picture as one self-contained page (v7.11):

```bash
uo --disk-report                     # → ./uo-disk-report.html
uo --disk-report ~/disk.html         # or any path you like
```

Charts, color-coded usage severity and click-to-sort tables for `/opt` apps
and deb packages — no CDN, no framework, opens offline in any browser.

## 📁 Project structure

```
ubuntu-optimizer/
├── ubuntu-optimizer.sh        ← the only file you execute (CLI + menu)
├── install.sh                 ← install / update / uninstall the tool itself
├── completions/uo             ← bash tab-completion for the uo command
├── docs/                      ← logo & README artwork (SVG)
├── lib/
│   ├── common.sh              ← colors, helpers, registry, logging
│   ├── cache.sh               ← TTL cache for costly operations
│   ├── timer.sh               ← systemd timer: scheduled updates / monitor ticks
│   ├── htmlreport.sh          ← self-contained HTML disk report (--disk-report)
│   ├── network.sh             ← network optimization & tests
│   ├── system.sh              ← system, memory, security, time
│   ├── fixnet.sh              ← creates & runs the bilingual fixnet script
│   ├── packages.sh            ← deb & tool installation
│   ├── targz.sh               ← smart tar.gz installer + AppImage
│   ├── github.sh              ← install/updates from GitHub Releases
│   ├── appmgmt.sh             ← full app removal from all sources
│   ├── snapflatpak.sh         ← snap/flatpak management & updates
│   ├── recovery.sh            ← system recovery + advanced tools
│   ├── undo.sh                ← one-command reversal of all optimizations
│   ├── profile.sh             ← curated presets: laptop / server / gaming / minimal
│   ├── selfupdate.sh          ← `--self-update`: version check + git/archive update
│   ├── fzf.sh                 ← `--fzf`: interactive fzf launcher over all actions
│   ├── i18n.sh                ← fa/en catalogs + `t()` + `--lang`/`--lang-show`
│   ├── boot.sh                ← `--boot`: boot time + slowest units + failed units
│   ├── autostart.sh           ← `--autostart`: manage XDG startup applications
│   ├── health.sh              ← `--health`: read-only system health snapshot
│   ├── bigfiles.sh            ← `--bigfiles`: the biggest files under a directory
│   ├── ports.sh               ← `--ports`: listening ports + exposure flags
│   ├── browserclean.sh        ← `--browser-clean`: browser cache cleanup
│   ├── dnsswitch.sh           ← `--dns`: preset switcher (shecan … adguard · auto)
│   ├── kernels.sh             ← `--kernel-list` / `--kernel-clean`: old-kernel cleanup
│   ├── swap.sh                ← `--swap` family: swapfile manager + swappiness
│   ├── report.sh              ← system status report
│   ├── jsonreport.sh          ← the same report as one JSON document
│   ├── doctor.sh              ← app health check & repair
│   ├── disk.sh                ← disk space analysis & cleanup
│   ├── gitssh.sh              ← GitHub SSH setup
│   └── menus.sh               ← menu engine & all menus
├── test/                      ← bats unit tests (common, appmgmt, github, undo, profile, jsonreport, selfupdate, reportfile, config, cache, timer, htmlreport, boot, autostart, health, bigfiles, ports, browserclean, dnsswitch, kernels, swap, syntax)
├── completions/               ← uo (bash) · _uo (zsh) — tab completion for every flag
├── .github/workflows/
│   ├── lint.yml               ← CI: shellcheck + syntax + bats on every push
│   └── website.yml            ← CI: build & publish the website to GitHub Pages
├── website/                   ← bilingual landing page (Next.js 16, fa/en) → GitHub Pages
├── README.md · README.fa.md · CHANGELOG.md · CONTRIBUTING.md · SECURITY.md · LICENSE
└── .shellcheckrc              ← project lint configuration
```

> Never execute the `lib/` files directly — always go through `ubuntu-optimizer.sh` (or `uo`).

---

## 🧪 Tested like a product

| Gate | Status |
|---|---|
| `bash -n` syntax check | ✅ all 35 shell files |
| ShellCheck (strict) | ✅ zero findings — enforced in CI |
| bats unit tests | ✅ 594 / 594 passing |
| `install.sh --check` | ✅ self-health verification built in |
| GitHub Actions CI | ✅ every push & pull request |

Run the full gate locally:

```bash
sudo apt install shellcheck bats   # one-time
bats test/
shellcheck -x ubuntu-optimizer.sh install.sh lib/*.sh
bash install.sh --check
```

---

## ❓ FAQ

<details>
<summary><b>Is it safe to run?</b></summary>

Every optimization writes to a **removable drop-in file**, not your main configs. Backups are created automatically (`fstab.bak`), sudoers edits are validated before activation, risky actions show explicit warnings and require confirmation, and `--dry-run` shows you *exactly* what would happen before anything runs. See [Safety first](#-safety-first).

</details>

<details>
<summary><b>Which distros are supported?</b></summary>

Designed and tested on Ubuntu (20.04+). Other Debian-family distributions generally work — network features need NetworkManager (`nmcli`), which is standard on desktop installs.

</details>

<details>
<summary><b>Can I undo everything?</b></summary>

Yes — see the [Undoing changes](#️-undoing-changes) box. Every file the tool creates is listed in [Files &amp; paths](#-files--paths-created-or-modified); delete them and reboot.

</details>

<details>
<summary><b>Why does it warn me about SSH?</b></summary>

The DNS and Wi-Fi power-saving steps restart your network connection. On a machine you're connected to *over* SSH, that would cut your session. The tool detects and warns before running them.

</details>

<details>
<summary><b>Does it need an internet connection?</b></summary>

Only for package installs/updates and network tests. All optimizations, reports, disk analysis and app management work offline.

</details>

<details>
<summary><b>فارسی هم دارید؟ / Do you support Persian?</b></summary>

بله! مستندات کامل به فارسی اینجاست: [README.fa.md](README.fa.md). The generated fixnet script is bilingual at runtime (English/Persian, auto-detected).

</details>

<details>
<summary><b>What's new in v7.0?</b></summary>

- MIT license + full repository infrastructure: CI, issue/PR templates, contributing &amp; security policy
- ~100× faster hot-path helpers (`normalize_name` and friends — no extra processes)
- Honest dry-run previews (no more fake `[dry-run] ✓` successes)
- New `--doctor`, `--disk`, `--disk-clean` commands · disk feature in the menu
- 6 new bats tests · ShellCheck-clean across the whole project

Full history: [CHANGELOG.md](CHANGELOG.md)

</details>

---

## 🗺 Roadmap

- [x] GitHub Actions CI (shellcheck + syntax + bats)
- [x] GitHub API token support (`GH_TOKEN` / `GITHUB_TOKEN`)
- [x] bash completion for CLI options
- [x] automated tests (bats) for `lib/common.sh`
- [x] `--dry-run` mode
- [x] 7.0: repository infrastructure (license, CI, templates, changelog)
- [ ] zsh completion
- [ ] bats coverage for every `lib/` module
- [ ] translation framework (fa / more languages)

---

## 🤝 Contribute · 🔒 Report issues

- Found a bug or have an idea? [Open an issue](https://github.com/CheginiSoroush/ubuntu-optimizer/issues) — templates are provided
- Want to hack on the tool? [CONTRIBUTING.md](CONTRIBUTING.md) has the dev setup, rules and PR checklist
- Security concerns: see [SECURITY.md](SECURITY.md) — do **not** open public issues for them
- History of every release: [CHANGELOG.md](CHANGELOG.md)

---

<div align="center">

## 👤 Author

**Soroush Chegini** · [@CheginiSoroush](https://github.com/CheginiSoroush)

<a href="https://github.com/CheginiSoroush">
  <img src="https://github.com/CheginiSoroush.png" width="90" alt="CheginiSoroush" style="border-radius:50%"/>
</a>

<br/>

If `uo` made your Ubuntu faster and cleaner, a ⭐ is the best compliment!

[![Stargazers](https://img.shields.io/github/stars/CheginiSoroush/ubuntu-optimizer?style=social)](https://github.com/CheginiSoroush/ubuntu-optimizer/stargazers)
[![Forks](https://img.shields.io/github/forks/CheginiSoroush/ubuntu-optimizer?style=social)](https://github.com/CheginiSoroush/ubuntu-optimizer/network/members)

<br/>

Made with ❤️ and pure Bash · [MIT](LICENSE) © Soroush Chegini

</div>
