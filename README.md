<div align="center">

# SecOps-Zsh

**A Hardened, Portable, and OPSEC-Ready Zsh Environment for Penetration Testers, Red/Blue Teamers & SecOps Engineers**

**Designed & Maintained by [Mostafa Mohamed (`Scorpion.OpS`)](https://github.com/Mostafa96-cybersecurity)**

![Platform](https://img.shields.io/badge/Platform-Parrot%20%7C%20Kali%20%7C%20Debian%20%7C%20Ubuntu-2ea44f?style=for-the-badge&logo=linux&logoColor=white) ![Shell](https://img.shields.io/badge/Shell-Zsh%20%2B%20Oh%20My%20Zsh%20%2B%20P10k-007ACC?style=for-the-badge&logo=gnu-bash&logoColor=white) ![Security](https://img.shields.io/badge/Supply%20Chain-Pinned%20Git%20SHAs-critical?style=for-the-badge&logo=git&logoColor=white) ![Audit](https://img.shields.io/badge/Audit-Read--Only%20Mode-informational?style=for-the-badge&logo=shield&logoColor=white) ![Python](https://img.shields.io/badge/Python-PEP%20668%20Safe%20\(pipx\)-3776AB?style=for-the-badge&logo=python&logoColor=white)

</div>

---

## 📑 Table of Contents

 1. [Overview & Design Philosophy](#-overview--design-philosophy)
 2. [Demo & Screenshots](#-demo--screenshots)
 3. [Core Features](#-core-features)
 4. [Supported Operating Systems](#-supported-operating-systems)
 5. [Quick Start](#-quick-start)
 6. [CLI Reference](#-cli-reference)
 7. [Prompt Layout & Smart Egress Routing](#-prompt-layout--smart-egress-routing)
 8. [Privacy Mode (`no-public-ip`)](#-privacy-mode-no-public-ip)
 9. [Built-in Workflow Helpers](#-built-in-workflow-helpers)
    * [Target & Network Utilities](#target--network-utilities)
    * [Lab Session Management (`lab-*`)](#lab-session-management-lab-)
    * [Productivity Aliases](#productivity-aliases)
10. [Security Audit & Hardening Engine](#-security-audit--hardening-engine)
    * [Local Configuration Audit (`--audit`)](#1-local-configuration-audit---audit)
    * [Package Security Audit (`--audit-packages`)](#2-package-security-audit---audit-packages)
    * [Allowlisted Permission Remediation (`--fix-permissions`)](#3-allowlisted-permission-remediation---fix-permissions)
11. [Complete Tools Inventory](#-complete-tools-inventory)
    * [Core Shell, Multiplexing & System Essentials](#1-core-shell-multiplexing--system-essentials)
    * [Networking, Reconnaissance & Penetration Testing](#2-networking-reconnaissance--penetration-testing)
    * [Security Auditing, Integrity & Hardening](#3-security-auditing-integrity--hardening)
    * [Search, Navigation & Productivity Utilities](#4-search-navigation--productivity-utilities)
    * [Development, Debugging & Linting Toolchain](#5-development-debugging--linting-toolchain)
    * [Python CLI Tools (`pipx` / PEP 668 Safe)](#6-python-cli-tools-pipx--pep-668-safe)
12. [Directory Structure](#-directory-structure)
13. [Wave Terminal Integration](#-wave-terminal-integration)
14. [Pinned Upstream Revisions](#-pinned-upstream-revisions)
15. [Troubleshooting](#-troubleshooting)
16. [Limitations & Disclaimer](#-limitations--disclaimer)
17. [Author & Credits](#-author--credits)

---

## 📖 Overview & Design Philosophy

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

## 📸 Demo & Screenshots

*(Live terminal mockups using generic RFC 5737 documentation IPs. Upload your sanitized screenshots inside an `assets/` folder in your repository to display them here.)*

### Screenshots Preview

<!-- Uncomment these lines once you add your screenshots to the assets/ directory --> <!-- ![SecOps-Zsh Main Prompt](assets/demo-prompt.png) ![SecOps-Zsh Security Audit](assets/demo-audit.png) ![SecOps-Zsh Lab Session](assets/demo-lab.png) -->

### 1. Active Engagement Prompt (VPN + Target + Smart Egress Route)

```text
╭─   user@host  ⇄ 10.0.0.2  ◎ 198.51.100.25  ~/Projects/Pentest-Tools/sessions/lab01  main   PUB:203.0.113.10  via:tun0   01-01-2026  12:00:00
╰─  ❯ settarget 198.51.100.25
[TARGET] 198.51.100.25

╭─   [LAB:lab01] user@host  ⇄ 10.0.0.2  ◎ 198.51.100.25  ~/Projects/Pentest-Tools/sessions/lab01  main   via:tun0   01-01-2026  12:00:05
╰─  ❯ no-public-ip
[PUB-IP] hidden (privacy mode ON)
```

### 2. Built-in Read-Only Security Audit (`--audit`)

```text
============================================================
 SecOps-Zsh | LOCAL SECURITY AUDIT
============================================================
[INFO] Account: user (UID 1000); home: /home/user; host: host
[INFO] Audit mode is read-only. It does not alter files, permissions, services, or accounts.
[PASS] Protected system file matches its expected owner/group/mode: /etc/passwd (root:root 644).
[PASS] Protected system file matches its expected owner/group/mode: /etc/shadow (root:shadow 640).
[PASS] Current account is not in the docker group.
[PASS] Managed Zsh file is owned by the current user and private (0600): /home/user/.zshrc.
[PASS] Managed Zsh file is owned by the current user and private (0600): /home/user/.p10k.zsh.
[PASS] No exposed group/other-writable PATH directories were found (duplicate PATH entries ignored).

-------------------- AUDIT SUMMARY --------------------
Checks reported: 32
High-risk findings: 0
Review items: 1
[INFO] Read-only audit completed. No remediation was applied.
-------------------------------------------------------
```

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

## 🖥 Supported Operating Systems

| Tier | Distributions | Notes |
| :--- | :--- | :--- |
| **Officially Targeted** | Parrot OS, Kali Linux, Debian, Ubuntu | Full package resolution and baseline security checks. |
| **Best-Effort** | Other Debian-derived distributions (`ID_LIKE=debian`) | Requires `apt-get`, `sudo`, and `python3`. |

> **Security Requirement:** Always execute `SecOps-Zsh.sh` as your **regular user account**, never directly as `root` or with `sudo bash`. The installer requests `sudo` only for privileged steps. Use `--with-root` if you explicitly want a separate, root-owned Zsh environment.

---

## 🚀 Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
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

*(Generic placeholder values shown below — RFC 5737 documentation IPs.)*

```text
╭─   user@host  ⇄ 10.0.0.2  ◎ 198.51.100.25  ~/SecOps-Zsh  main       PUB:203.0.113.10  via:tun0   01-01-2026  12:00:00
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

### 2. Package Security Audit (`--audit-packages`)

* Counts installed `dpkg` packages and upgradable APT packages.
* Runs `debsums -c` (when installed) to flag altered package files.
* Runs `debsecan --format detail` on Debian hosts to surface Debian Security Tracker CVE advisories.
* Audits `/etc/apt/sources.list` and `/etc/apt/sources.list.d/*` for plaintext `http://` repositories (automatically redacting embedded credentials if present).
* Reports summary counts of SUID/SGID binaries and capability-enabled files.

### 3. Allowlisted Permission Remediation (`--fix-permissions`)

* **Preview First**: Shows every proposed `owner:group mode` change and skips unsafe paths (symlinks or non-regular files).
* **Tighten-Only Bitmask**: Computes `target = current & baseline` so it can **never** grant new permission bits.
* **TOCTOU Check & Validation**: Re-verifies file type immediately before running `sudo chown`/`chmod`, creates `0600` backups for `~/.zshrc` and `~/.p10k.zsh`, and validates sudo policy with `visudo -c`.

---

## 🧰 Complete Tools Inventory

SecOps-Zsh installs a curated stack of **Core (required)** and **Optional (best-effort)** tools resolved dynamically against your distribution's APT repositories.

### 1. Core Shell, Multiplexing & System Essentials

| Tool / Package | Type | Description |
| :--- | :---: | :--- |
| `zsh` | Core | Powerful Unix shell configured with Oh My Zsh, Powerlevel10k, history sharing (`50,000` lines), `AUTO_CD`, and `EXTENDED_GLOB`. |
| `git` | Core | Distributed version control system used for pinned upstream checkouts and repository workflows. |
| `curl` | Core | Versatile CLI HTTP/S client used for API testing, file transfers, and public IP lookups. |
| `ca-certificates` | Core | Common root SSL/TLS certificate bundle required for trusted HTTPS connections. |
| `passwd` | Core | Provides `chsh` and account management utilities to switch the default login shell to Zsh. |
| `tmux` | Core | Terminal multiplexer essential for multi-pane engagements and automatic `lab-start` session logging (`pipe-pane`). |
| `btop` *(fallback: `htop`)* | Core | Interactive terminal resource monitor for CPU, memory, disk, network, and running processes. |
| `wget` | Optional | Non-interactive network downloader ideal for retrieving payloads, wordlists, and artifacts. |
| `less` / `man-db` | Optional | Pager with ANSI color support (`LESS='-R'`) and local manual pages (`man`). |
| `zip` / `unzip` / `tree` | Optional | Archive compression/extraction tools and colorized directory-tree visualization. |

### 2. Networking, Reconnaissance & Penetration Testing

| Tool / Package | Type | Description |
| :--- | :---: | :--- |
| `nmap` | Core | Industry-standard network scanner for host discovery, port scanning, service enumeration, and NSE scripting. |
| `netcat-openbsd` / `netcat-traditional` | Core | Swiss-army knife (`nc`) for TCP/UDP connections, banner grabbing, listeners, and port checks. |
| `tcpdump` | Core | Lightweight packet analyzer for capturing and inspecting live network traffic directly in the terminal. |
| `dnsutils` / `bind9-dnsutils` | Core | DNS reconnaissance tools (`dig`, `nslookup`, `host`) for querying records and zone transfers. |
| `whois` | Core | Queries domain registration, IP block ownership, and ASN information. |
| `traceroute` | Core | Traces the network path (hops and latency) packets take to reach a target host. |
| `iproute2` | Core | Modern Linux networking suite (`ip`, `ss`) powering `vpn_ip`, `via:<dev>` egress detection, and `netports`. |
| `iputils-ping` | Core | ICMP reachability and round-trip latency testing tool (`ping`). |
| `openssl` | Core | Cryptography toolkit for inspecting TLS/SSL certificates, testing ciphers, hashing, and generating keys. |
| `arp-scan` | Optional | Layer-2 ARP scanner for fast host discovery on local Ethernet/Wi-Fi segments. |
| `smbclient` | Optional | FTP-like client for enumerating, connecting to, and transferring files from SMB/CIFS shares. |
| `ldap-utils` | Optional | Active Directory & LDAP query utilities (`ldapsearch`, etc.) for directory enumeration. |

### 3. Security Auditing, Integrity & Hardening

| Tool / Package | Type | Description |
| :--- | :---: | :--- |
| `acl` | Optional | Provides `getfacl`/`setfacl` so `--audit` can evaluate POSIX Access Control Lists on parent directories. |
| `libcap2-bin` | Optional | Provides `getcap` to inspect Linux file capabilities on executables during `--audit`. |
| `debsums` | Optional | Verifies MD5 checksums of installed Debian/APT package files against their original vendor manifests (`--audit-packages`). |
| `debsecan` *(Debian only)* | Optional | Matches installed Debian packages against the Debian Security Tracker CVE feed during `--audit-packages`. |

### 4. Search, Navigation & Productivity Utilities

| Tool / Package | Type | Description |
| :--- | :---: | :--- |
| `fzf` | Optional | Interactive fuzzy finder integrated with Zsh key-bindings and tab completion (`Ctrl+R` history search, `Ctrl+T` files). |
| `zoxide` | Optional | Smart `cd` replacement (`z`) that learns your most frequently used directories for instant navigation. |
| `ripgrep` (`rg`) | Optional | Ultra-fast recursive regex search tool that respects `.gitignore` rules. |
| `jq` | Optional | Lightweight CLI JSON processor for slicing, filtering, and formatting API responses and scan outputs. |
| `bat` | Optional | Modern `cat` clone with syntax highlighting, line numbers, and Git integration (`bcat` alias). |
| `file` | Optional | Identifies true file types using magic-byte signatures rather than file extensions. |
| `binutils` | Optional | Binary inspection utilities (`strings`, `objdump`, `readelf`, `nm`) useful for triage and reverse engineering. |
| `xxd` | Optional | Creates hex dumps of binary files and can reverse hex dumps back into binary form. |

### 5. Development, Debugging & Linting Toolchain

| Tool / Package | Type | Description |
| :--- | :---: | :--- |
| `python3` / `python3-venv` | Core | Python 3 runtime and virtual environment support (also initializes `~/Projects/Python/.venv`). |
| `python3-pip` / `pipx` | Optional | Package management and isolated CLI app runner that complies with PEP 668. |
| `gcc` / `g++` / `make` / `build-essential` | Optional | GNU C/C++ compilers and build toolchain for compiling exploits, PoCs, and native tools. |
| `gdb` | Optional | GNU Debugger for dynamic analysis, crash investigation, and binary debugging. |
| `nodejs` / `npm` | Optional | JavaScript runtime and package manager *(automatically skipped if `node` is already installed to avoid conflicts)*. |
| `golang-go` | Optional | Go compiler and toolchain for building modern security and cloud-native utilities. |
| `shellcheck` | Optional | Static analysis linter for Bash/sh scripts to catch bugs and quoting issues early. |
| `shfmt` | Optional | Shell script formatter for maintaining clean, consistent indentation and style. |

### 6. Python CLI Tools (`pipx` / PEP 668 Safe)

Installed inside isolated `pipx` virtual environments so the OS Python remains completely untouched:

| Tool | Pinned Version | Description |
| :--- | :---: | :--- |
| `ruff` | `0.17.8` | Extremely fast Python linter and code formatter written in Rust. |
| `pytest` | `9.2.0` | Standard Python testing framework for writing and running unit/integration tests. |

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

---

## 👨‍💻 Author & Credits

Designed and maintained by **Mostafa Mohamed** (`Scorpion.OpS`).

* **GitHub:** [@Mostafa96-cybersecurity](https://github.com/Mostafa96-cybersecurity)
* **Project:** [SecOps-Zsh](https://github.com/Mostafa96-cybersecurity/SecOps-Zsh)
