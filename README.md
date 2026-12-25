<div align="center">

# SecOps-Zsh

**A Hardened, Portable, and OPSEC-Ready Zsh Environment for Penetration Testers, Red/Blue Teamers & SecOps Engineers**

![Platform](https://img.shields.io/badge/Platform-Parrot%20%7C%20Kali%20%7C%20Debian%20%7C%20Ubuntu-2ea44f?style=for-the-badge&logo=linux&logoColor=white) ![Shell](https://img.shields.io/badge/Shell-Zsh%20%2B%20Oh%20My%20Zsh%20%2B%20P10k-007ACC?style=for-the-badge&logo=gnu-bash&logoColor=white) ![Security](https://img.shields.io/badge/Supply%20Chain-Pinned%20Git%20SHAs-critical?style=for-the-badge&logo=git&logoColor=white) ![Audit](https://img.shields.io/badge/Audit-Read--Only%20Mode-informational?style=for-the-badge&logo=shield&logoColor=white) ![Python](https://img.shields.io/badge/Python-PEP%20668%20Safe%20\(pipx\)-3776AB?style=for-the-badge&logo=python&logoColor=white)

[Quick Start](#-quick-start) • [Features](#-core-features) • [Prompt & Egress](#-prompt-layout--smart-egress-routing) • [Helpers](#-built-in-workflow-helpers) • [Security Audit](#-security-audit--hardening-engine) • [CLI Reference](#-cli-reference) • [Troubleshooting](#-troubleshooting)

</div>

---

## 📖 Overview

**SecOps-Zsh** is a single-file, self-contained Bash installer (`SecOps-Zsh.sh`) that provisions a reproducible, security-hardened **Zsh** workspace on **Debian-family** Linux systems—including cloud VPS instances operating behind NAT.

Unlike typical dotfile installers that pipe remote scripts directly into a shell (`curl | sh`), overwrite existing configurations silently, or leak sensitive operational data on screen, **SecOps-Zsh** is engineered around **defensive reliability, immutable supply-chain pinning, atomic file writes, and built-in OPSEC controls**.

### Why SecOps-Zsh?

| Problem in Typical Zsh Scripts | How SecOps-Zsh Solves It |
| :--- | :--- |
| Unverified `curl \| sh` remote execution | Clones upstream repos and pins them to **reviewed, immutable Git commit SHAs**. |
| Corrupted `.zshrc` or broken login shell | Writes to temporary files, validates syntax with `zsh -n`, sets mode `0600`, and replaces files **atomically**. |
| Shared user-writable files sourced by `root` | `--with-root` builds a **fully isolated, root-owned** environment under `/root/` with automatic shell rollback on failure. |
| Real public IP leaked during demos/recordings | One-command persistent **Privacy Mode (`no-public-ip`)** hides `PUB:<ip>` while keeping `via:<dev>` active. |
| Breaking system Python on Debian 12+/Kali/Ubuntu | Uses **`pipx`** exclusively for pinned Python CLI tools (`ruff`, `pytest`), keeping system Python untouched (PEP 668 compliant). |
| Risky `chmod -R` remediation scripts | `--fix-permissions` is **strictly allowlisted** and only ever *tightens* bits (`current & baseline`) after interactive confirmation. |

---

## ✨ Core Features

* **Hardened Installer Architecture**: Runs under `set -Eeuo pipefail` with `umask 077`, an `ERR` trap for temporary-file cleanup, symlink refusal on managed config paths, and private timestamped backups (`0600`).
* **Immutable Supply-Chain Pinning**: Verifies exact commit SHAs and clean working trees (no tracked, staged, or untracked changes) for `Oh My Zsh`, `Powerlevel10k`, `zsh-autosuggestions`, and `zsh-syntax-highlighting`.
* **Dual-Context Powerlevel10k Prompt**: Displays OS icon, `user@host` (or `[LAB:<target>]`), live VPN IPv4 (`⇄ <ip>`), active target (`◎ <target>`), directory, Git status, cached public IP (`PUB:<ip>`), per-target egress interface (`via:<dev>`), exit status, command duration, and timestamp.
* **Persistent Privacy Mode (`no-public-ip`)**: Toggles public IP visibility off across all new shell sessions for clean screenshots, livestreams, and client demos.
* **Isolated Lab Session Manager (`lab-*`)**: Creates per-target workspaces (`evidence/`, `logs/`, `scans/`, `notes/`) with `0700` permissions, `noclobber` note files, history export, and automatic `tmux pipe-pane` logging.
* **Pentest & Network Helpers**: Built-in `settarget`, `cleartarget`, `vpnip`, `serve` (with ready-to-paste `wget`, `curl`, and `certutil` commands), and `ports` (Nmap `.gnmap` parser).
* **Read-Only Local Security Audit (`--audit`)**: Inspects critical system files, `sudoers`, high-privilege groups, container sockets, `PATH`, world-writable directories, SUID/SGID binaries, Linux capabilities, and scheduled tasks.
* **Package Security & Integrity Audit (`--audit-packages`)**: Reports upgradable APT packages, `debsums -c` file-integrity differences, Debian Security Tracker CVEs (`debsecan`), and plaintext HTTP APT sources.
* **Optional Wave Terminal Integration**: Automatically detects Wave (`wsh`) and applies a custom `secops-zsh` theme with safe atomic JSON merging and private backups.

---

## 🖥 Supported Systems

| Tier | Distributions | Notes |
| :--- | :--- | :--- |
| **Officially Targeted** | Parrot OS, Kali Linux, Debian, Ubuntu | Full package resolution and baseline security checks. |
| **Best-Effort** | Other Debian-derived distributions (`ID_LIKE=debian`) | Requires `apt-get`, `sudo`, and `python3`. |

> **Security Requirement:** Always execute `SecOps-Zsh.sh` as your **regular user account**, never directly as `root` or with `sudo bash`. The installer requests `sudo` only for privileged steps. Use `--with-root` if you explicitly want a separate, root-owned Zsh environment.

---

## 🚀 Quick Start

```bash
# 1. Clone the repository (or place SecOps-Zsh.sh in a working directory)
git clone <your-repo-url> SecOps-Zsh
cd SecOps-Zsh

# 2. Make the installer executable
chmod +x SecOps-Zsh.sh

# 3. Standard installation (current user) + automatic read-only local audit
bash SecOps-Zsh.sh

# 4. Optional: Install for both current user and an isolated root environment
bash SecOps-Zsh.sh --with-root
```

At the end of an interactive installation, you will be prompted to switch directly into your new Zsh login shell (`exec zsh -l`).

> **Tip:** If you already have an open Zsh session after upgrading, reload it with `source ~/.zshrc` or start a fresh login shell via `exec zsh -l`.

---

## 🧭 CLI Reference

| Flag / Option | Description | Modifies System? |
| :--- | :--- | :---: |
| *(none)* | Installs APT packages, clones pinned OMZ/P10k/plugins, installs `ruff` & `pytest` via `pipx`, writes `~/.zshrc` & `~/.p10k.zsh` (`0600`), configures Wave (if present), sets default shell, runs `--audit`, and offers to launch Zsh. | **Yes** |
| `--with-root` | Performs the standard installation **plus** creates an isolated root-owned `/root/.oh-my-zsh`, `/root/.zshrc`, and `/root/.p10k.zsh` (`0600`) and updates `root`'s login shell with automatic rollback on failure. | **Yes** |
| `--audit` | Runs the **read-only** local privilege-escalation configuration audit. | **No** |
| `--audit-packages` | Runs a **read-only** package audit (upgradable count, `debsums -c`, Debian `debsecan` CVEs, plaintext HTTP APT sources, SUID/capability counts). | **No** |
| `--fix-permissions` *(or `--fix-permission`)* | Displays a preview of **allowlisted** permission/ownership corrections (`current & baseline`) on critical system files and managed Zsh configs. Validates `visudo -c` after applying. | **Only after `[y/N]`** |
| `--update` | Refreshes APT indexes, shows a simulated `--with-new-pkgs` upgrade preview, applies upgrades after confirmation, and reapplies reviewed `pipx` pins (`ruff`, `pytest`) if already installed. | **Only after `[y/N]`** |
| `-h`, `--help` | Prints usage information and exits. | **No** |

---

## 🎨 Prompt Layout & Smart Egress Routing

```text
╭─   secops1010@vps01  ⇄ 10.10.14.23  ◎ 10.10.10.20  ~/SecOps-Zsh  main       PUB:92.5.123.130  via:tun1   25-12-2026  21:50:00
╰─  ❯
```

### Left Prompt Segments

| Segment | Description | Visual |
| :--- | :--- | :--- |
| `os_icon` | Linux distribution icon (requires a Nerd Font). | Green distribution glyph |
| `context` | `user@host` (switches to `[LAB:<target>] user@host` inside `lab-start`). | Bold violet (user) / bold red (`root`) |
| `vpn_ip` | First active IPv4 tunnel matching `tun*`, `tap*`, `wg*`, or `ppp*`. | Cyan `⇄ <ip>` |
| `target` | Active engagement target configured via `settarget`. | Red `◎ <target>` |
| `dir` | Shortened working directory (`POWERLEVEL9K_DIR_SHORTEN_LENGTH=3`). | Blue with bold anchor |
| `vcs` | Active Git branch and repository status. | Yellow |
| `prompt_char` | Command input symbol (`❯`). | Green on success / red on error |

### Right Prompt Segments

| Segment | Description |
| :--- | :--- |
| `egress_ip` | **`PUB:<ip>`**: External IPv4 queried from `api.ipify.org` → `icanhazip.com` → `ifconfig.me` (`2s` timeout) and cached in `~/.cache/secops-pubip` for **30 minutes**.<br>**`via:<dev>`**: Live `ip -4 route get "$TARGET"` check showing the exact outgoing interface for `$TARGET`—**cyan** for VPN tunnels (`tun*`/`tap*`/`wg*`/`ppp*`) and **yellow** for direct interfaces (e.g., `eth0` in split-tunnel setups). |
| `status` | Exit status indicator of the last executed command. |
| `command_execution_time` | Displayed automatically when a command runs for `>= 2` seconds. |
| `time` | Current local date and time (`DD-MM-YYYY  HH:MM:SS`). |

---

## 🔒 Privacy Mode (`no-public-ip`)

When recording videos, streaming, or sharing screenshots, hide your public IP persistently across all new shells with a single command:

```zsh
no-public-ip           # Enable privacy mode (hides PUB:<ip>)
no-public-ip on        # Same as above
no-public-ip off       # Disable privacy mode (shows PUB:<ip> again)
show-public-ip         # Shortcut to restore PUB:<ip>
no-public-ip status    # Check current privacy state
no-public-ip -h        # Display help
```

* Creates `~/.config/secops-no-public-ip` with mode `0600` and exports `SECOPS_HIDE_PUBIP=1`.
* Does **not** hide `via:<dev>`, since the egress interface name does not expose your public IP address.

---

## 🛠 Built-in Workflow Helpers

### Target & Network Utilities

| Command | Usage | Description |
| :--- | :--- | :--- |
| `settarget` | `settarget <ip-or-host>` | Exports `$TARGET`, reloads Powerlevel10k, and activates `◎ <target>` + `via:<dev>` routing checks. |
| `cleartarget` | `cleartarget` | Unsets `$TARGET` and reloads the prompt. |
| `vpnip` | `vpnip` | Prints the active VPN IPv4 (`tun*`/`tap*`/`wg*`/`ppp*`), falling back to the cached/fetched public IP. |
| `serve` | `serve [port]` | Launches `python3 -m http.server` (default: `8000`) and prints copy-paste `wget`, `curl`, and Windows `certutil` commands using `vpnip`. |
| `ports` | `ports <file.gnmap>` | Extracts all open ports from an Nmap greppable file as a comma-separated list (e.g., `22,80,443,8080`). |

### Lab Session Management (`lab-*`)

| Command | Usage | Description |
| :--- | :--- | :--- |
| `lab-start` | `lab-start <target>` | Validates target name (`^[[:alnum:]._-]+$`), sets `umask 077`, creates `~/Projects/Pentest-Tools/sessions/<target>/{evidence,logs,scans,notes}` (`0700`), updates prompt to `[LAB:<target>]`, saves state to `~/.secops-lab-last`, and enables `tmux pipe-pane` logging when running inside `tmux`. |
| `lab-note` | `lab-note` | Creates a timestamped, collision-safe `0600` note in `notes/` using `noclobber` and opens it in `$EDITOR`. |
| `lab-log` | `lab-log` | Exports session command history (excluding `lab-*` commands) to `logs/commands-<timestamp>.txt` (`0600`). |
| `lab-status` | `lab-status` | Prints active lab target, start time, workspace path, account, and current time. |
| `lab-end` | `lab-end` | Stops `tmux` pane logging, restores the original `umask`, clears lab variables, and resets the prompt context. |

### Productivity Aliases

| Alias | Command | Purpose |
| :--- | :--- | :--- |
| `ll` / `la` / `l` | `ls -lah` / `ls -A` / `ls -CF` | Colorized directory listings. |
| `bcat` / `bat` | `bat --paging=never ...` | Syntax-highlighted file viewer (auto-maps `batcat` on Debian/Ubuntu). |
| `labcd` | `cd "${LAB_SESSION_DIR:-...}"` | Jump to the active lab workspace (or `~/Projects/Pentest-Tools`). |
| `labscan` / `labnotes` / `labevidence` / `lablogs` | `labcd && cd <subdir>` | Quick navigation into session subdirectories. |
| `netports` / `listening` | `sudo ss -tulpn` / `sudo ss -ltnp` | Inspect active listening sockets and owning processes. |
| `now` | `date "+%d-%m-%Y %H:%M:%S"` | Print current timestamp. |

---

## 🛡 Security Audit & Hardening Engine

### 1. Local Configuration Audit (`--audit`)

A strictly **read-only** audit that classifies findings into `[PASS]`, `[REVIEW]`, `[HIGH RISK]`, and `[INFO]`:

1. **Critical System File Baselines**: Verifies ownership, group, mode, and symlink status for `/etc/passwd`, `/etc/group`, `/etc/shadow`, `/etc/gshadow`, `/etc/sudoers`, `/etc/sudoers.d/*`, `/etc/ld.so.preload`, `/etc/ld.so.conf`, `/etc/ssh/ssh_host_*_key*`, and `/etc/ssh/sshd_config`.
2. **Sudo Policy Validation**: Checks syntax with `visudo -c` and inspects non-interactive `sudo -n -l` output for `NOPASSWD` rules.
3. **High-Privilege Groups & Container Sockets**: Evaluates `docker`, `lxd`, and `disk` group membership and checks effective writability of standard Docker/Podman sockets (`/run/docker.sock`, `/var/run/docker.sock`, `/run/podman/podman.sock`, `/run/user/<uid>/podman/podman.sock`).
4. **Home & Shell Startup Files**: Ensures `$HOME` is owned by the current user and not group/world-writable; checks `~/.zshrc`, `~/.p10k.zsh`, `~/.zshenv`, `~/.zprofile`, `~/.bashrc`, and `~/.profile` for symlinks, ownership, and ACL-aware reachability.
5. **PATH & World-Writable Directories**: Deduplicates `PATH` entries and reports exposed group/other-writable directories as well as world-writable directories missing the sticky bit across `/etc`, `/usr/local`, `/opt`, `/var/spool`, `/home`, `/tmp`, and `/var/tmp`.
6. **SUID/SGID & Linux Capabilities**: Scans standard executable directories (`/usr/bin`, `/usr/sbin`, `/bin`, `/sbin`, `/usr/local/bin`, `/usr/local/sbin`) for risky SUID/SGID files and enumerates file capabilities via `getcap`.
7. **Scheduled Tasks & Startup Paths**: Audits `/etc/cron.*`, `/var/spool/cron`, systemd unit directories, `/etc/profile.d`, `/etc/pam.d`, and `/etc/ld.so.conf.d` (correctly recognizing Debian-family per-user crontabs owned by `<user>:crontab` with mode `0600`).

### 2. Allowlisted Remediation (`--fix-permissions`)

* **Preview First**: Shows every proposed `owner:group mode` change and skips unsafe paths (symlinks or non-regular files).
* **Tighten-Only Bitmask**: Computes `target = current & baseline` so it can **never** grant new permission bits.
* **TOCTOU Check & Validation**: Re-verifies file type immediately before running `sudo chown`/`chmod`, creates `0600` backups for `~/.zshrc` and `~/.p10k.zsh`, and validates sudo policy with `visudo -c`.

---

## 📦 Installed Packages

* **Core (Required)**: `zsh`, `git`, `curl`, `ca-certificates`, `python3`, `python3-venv`, `passwd`, `tmux`, `nmap`, `netcat-openbsd`/`netcat-traditional`, `tcpdump`, `dnsutils`/`bind9-dnsutils`, `whois`, `traceroute`, `iproute2`, `iputils-ping`, `openssl`, `btop` *(fallback: `htop`)*.
* **Optional (Best-Effort)**: `wget`, `fzf`, `zoxide`, `ripgrep`, `jq`, `file`, `binutils`, `xxd`, `python3-pip`, `pipx`, `gcc`, `g++`, `make`, `build-essential`, `gdb`, `nodejs`/`npm` *(skipped if `node` is already installed)*, `golang-go`, `shellcheck`, `shfmt`, `tree`, `unzip`, `zip`, `less`, `man-db`, `arp-scan`, `smbclient`, `ldap-utils`, `acl`, `libcap2-bin`, `debsums`, `debsecan` *(Debian only)*, `bat`.
* **Python CLI Tools (`pipx`)**: Pinned `ruff==0.17.8` and `pytest==9.2.0`.

---

## 📂 Directory Structure

```text
~/Projects/
├── Bash/
├── C/
├── CPP/
├── Go/
├── JavaScript/
├── Pentest-Tools/
│   └── sessions/
│       └── <target>/
│           ├── evidence/   (0700)
│           ├── logs/       (0700)
│           ├── notes/      (0700)
│           └── scans/      (0700)
└── Python/
    └── .venv/
```

---

## 🌊 Wave Terminal Integration

If both `wsh` and `~/.config/waveterm` are detected, SecOps-Zsh creates private backups (`0600`) of `settings.json` and `termthemes.json`, validates existing JSON objects, and atomically applies the `secops-zsh` theme with:

* **Font Size**: `16`
* **Transparency**: `0.45`
* **Cursor**: Blinking `bar`
* **Local Shell Path**: Resolved absolute path to `zsh`

---

## 🔐 Pinned Upstream Revisions

To guarantee deterministic and auditable builds, SecOps-Zsh pins upstream checkouts to the following commit hashes:

| Component | Repository | Pinned Commit SHA |
| :--- | :--- | :--- |
| **Oh My Zsh** | `ohmyzsh/ohmyzsh` | `85eb471f60886ff4344dc7ede65b247640ccb287` |
| **Powerlevel10k** | `romkatv/powerlevel10k` | `00919c410b0b831044202028b0d77caa1a3a2f5a` |
| **zsh-autosuggestions** | `zsh-users/zsh-autosuggestions` | `85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5` |
| **zsh-syntax-highlighting** | `zsh-users/zsh-syntax-highlighting` | `0c549153c86faeac6078497c9c34a4abb11da001` |

---

## 🩹 Troubleshooting

| Issue | Solution |
| :--- | :--- |
| Prompt icons appear as boxes (`□`) | Install a Nerd Font (e.g., `MesloLGS NF`) and set it as your terminal emulator's font. |
| Helper command not found (e.g., `no-public-ip`) | Run `source ~/.zshrc` or restart your shell with `exec zsh -l`. Verify with `whence -v no-public-ip`. |
| Slow prompt in offline / air-gapped labs | Run `no-public-ip` to disable external public IP lookups completely. |
| Stale public IP shown in prompt | Clear the 30-minute cache manually: `rm -f ~/.cache/secops-pubip`. |
| Existing `.oh-my-zsh` commit mismatch error | SecOps-Zsh intentionally refuses to overwrite unverified checkouts. Move or back up the existing directory before rerunning. |

---

## ⚠️ Limitations & Disclaimer

* `--audit` is a **local configuration audit**, not a CVE scanner, exploit verification tool, or EDR. It cannot guarantee that a host is free of vulnerabilities.
* SUID/SGID and container socket checks cover **standard system paths** only; custom application paths are outside its scope.
* Always review exported command logs (`lab-log`) and `tmux` pane logs before sharing, as terminal sessions may contain credentials, API keys, or session tokens.
