<div align="center">

# SecOps-Zsh

**A Portable, Hardened, and Deterministic Zsh Environment for Cybersecurity & Network Engineering**

[![Platform](https://img.shields.io/badge/Platform-Parrot%20%7C%20Kali%20%7C%20Debian%20%7C%20Ubuntu-2ea44f?style=flat-square)](#2-compatibility--requirements) [![Shell](https://img.shields.io/badge/Shell-Zsh%20%2B%20Powerlevel10k-89e051?style=flat-square)](#10-zsh-environment--lab-session-helpers-lab-) [![Security](https://img.shields.io/badge/Mode-Hardened%20%26%20Commit--Pinned-0969da?style=flat-square)](#5-built-in-security--hardening) [![Release](https://img.shields.io/badge/Release-v3-orange?style=flat-square)](#3-quick-installation)

**Author:** `[Mostafa Mohamed]`\

</div>

---

## Table of Contents

 1. [Overview & Design Philosophy](#1-overview--design-philosophy)
 2. [Compatibility & Requirements](#2-compatibility--requirements)
 3. [Quick Installation](#3-quick-installation)
 4. [CLI Modes & Commands](#4-cli-modes--commands)
 5. [Built-in Security & Hardening](#5-built-in-security--hardening)
 6. [Complete Tools & Packages Reference](#6-complete-tools--packages-reference)
    * [Shell & Productivity](#61-shell--productivity)
    * [Networking & Pentesting Baseline](#62-networking--pentesting-baseline)
    * [Binary Analysis & Security Auditing](#63-binary-analysis--security-auditing)
    * [Development, Compilers & Testing](#64-development-compilers--testing)
    * [Zsh Framework & Pinned Plugins](#65-zsh-framework--pinned-plugins)
    * [Project Directory Layout](#66-project-directory-layout)
 7. [Local Security Audit (`--audit`)](#7-local-security-audit---audit)
 8. [Permission Remediation (`--fix-permissions`)](#8-permission-remediation---fix-permissions)
 9. [Package & Update Audit (`--audit-packages` & `--update`)](#9-package--update-audit---audit-packages----update)
10. [Zsh Environment & Lab Session Helpers (`lab-*`)](#10-zsh-environment--lab-session-helpers-lab-)
11. [Wave Terminal Integration](#11-wave-terminal-integration)
12. [Troubleshooting](#12-troubleshooting)
13. [Rollback & Uninstallation](#13-rollback--uninstallation)

---

## 1. Overview & Design Philosophy

`SecOps-Zsh` is a **complete environment provisioner, workspace organizer, and local security auditor** built for penetration testers, SOC analysts, and network engineers. Rather than simply dropping dotfiles onto a system, it enforces three core principles:

* **Deterministic & Hardened Installation:** Pins Oh My Zsh, Powerlevel10k, and Zsh plugins to immutable, reviewed *Commit Hashes*, using atomic file writes and private permissions (`0600`).
* **Target-Isolated Workspaces:** Ships with built-in `lab-*` functions that separate scans, notes, evidence, and command logs for every target inside locked-down (`0700`) session directories.
* **Safe, Read-Only Auditing:** Inspects system files, `sudoers`, privileged groups, container sockets, `PATH`, SUID/SGID binaries, and scheduled tasks without making unauthorized changes.

---

## 2. Compatibility & Requirements

| Requirement | Details |
| :--- | :--- |
| **Supported OS** | **Parrot OS**, **Kali Linux**, **Debian**, **Ubuntu** *(other Debian-family distros run best-effort)* |
| **Execution User** | Standard user account with `sudo` access (**do not run directly with `sudo` or as `root`**) |
| **Core Prerequisites** | `apt-get`, `python3`, `sudo`, and an active internet connection |

---

## 3. Quick Installation

```bash
# 1. Optional: make the script executable
chmod +x SecOps-Zsh-v3.sh

# 2. Run the installer for the current user
bash SecOps-Zsh-v3.sh
```

At the end of the installation and local security audit, you will be prompted to switch directly into your new shell:

```text
[SecOps-Zsh] Switch this terminal into your new Zsh session now? [Y/n]
```

Press **Enter** or type `y` to immediately launch your new **Zsh** login session (`exec "$ZSH_BIN" -l`) with Powerlevel10k and all `lab-*` helpers loaded.

> **Tip:** To also provision an isolated, root-owned Zsh setup under `/root`, run:
>
> ```bash
> bash SecOps-Zsh-v3.sh --with-root
> ```

---

## 4. CLI Modes & Commands

| Command | Mode | Description |
| :--- | :--- | :--- |
| `bash SecOps-Zsh-v3.sh` | Install | Full setup, private backups of existing configs, read-only audit, and optional switch to Zsh. |
| `bash SecOps-Zsh-v3.sh --with-root` | Install + Root | Same as above, plus an **isolated, root-owned** copy under `/root`. |
| `bash SecOps-Zsh-v3.sh --audit` | Read-Only | Runs only the local privilege-escalation configuration audit. |
| `bash SecOps-Zsh-v3.sh --fix-permissions` | Interactive | Previews and optionally tightens an allowlist of risky system and managed config permissions. |
| `bash SecOps-Zsh-v3.sh --audit-packages` | Read-Only | Audits `dpkg`/`apt` upgrades, `debsums` integrity, `debsecan` CVEs (Debian), and APT HTTP sources. |
| `bash SecOps-Zsh-v3.sh --update` | Interactive | Simulates APT upgrades and reapplies pinned `ruff` and `pytest` versions via `pipx`. |
| `bash SecOps-Zsh-v3.sh --help` | Info | Prints quick usage help. |

---

## 5. Built-in Security & Hardening

* **Strict Shell Options:** Runs with `set -Eeuo pipefail`, `umask 077`, and an `ERR` trap that automatically cleans up temporary files on failure.
* **Commit Pinning:** Oh My Zsh, Powerlevel10k, `zsh-autosuggestions`, and `zsh-syntax-highlighting` are pinned to exact commit hashes. Unapproved or modified checkouts are preserved untouched and halt installation.
* **Symlink Defense:** Refuses to follow or replace symlinks for managed configs (`.zshrc`, `.p10k.zsh`), root configs, and allowlisted system files.
* **Atomic Writes & Validation:** New configs are written to temp files, syntax-checked with `zsh -n`, locked to `0600`, and moved atomically (`mv -f` / `os.replace`).
* **Root Isolation:** When using `--with-root`, `root` gets its own independent Oh My Zsh tree and plugins owned by `root:root` so a privileged shell never sources user-writable code.
* **PEP 668 Safe Python:** Never runs `sudo pip`. Installs CLI Python tools (`ruff`, `pytest`) exclusively via `pipx` and initializes an isolated virtual environment at `~/Projects/Python/.venv`.

---

## 6. Complete Tools & Packages Reference

### 6.1 Shell & Productivity

| Tool / Package | Type | Purpose & How It Helps |
| :--- | :--- | :--- |
| **`zsh`** | Core | Fast, extensible login shell supporting advanced completion, themes, and plugins. |
| **`tmux`** | Core | Terminal multiplexer for split panes, multiple windows, and persistent background sessions (e.g., long scans). |
| **`btop`** / **`htop`** | Core | Interactive system resource monitor (CPU, RAM, disk, network, processes). Prefers `btop`, falls back to `htop`. |
| **`passwd` (`chsh`)** | Core | System utility used to safely change the default login shell to `zsh`. |
| **`fzf`** | Optional | Blazing-fast interactive fuzzy finder for files, directories, and command history (`Ctrl+R`). |
| **`zoxide`** | Optional | Smart `cd` replacement that learns your most-used directories (`z <partial-name>`). |
| **`ripgrep` (`rg`)** | Optional | Ultra-fast recursive text search across codebases and logs (respects `.gitignore`). |
| **`bat` (`bcat`)** | Optional | Modern `cat` alternative with syntax highlighting, line numbers, and Git diff markers. |
| **`jq`** | Optional | Command-line JSON processor for filtering and formatting API responses and tool outputs. |
| **`tree`** | Optional | Displays directory structures as a colorized tree (`alias tree='tree -C'`). |
| **`wget` / `curl`** | Optional / Core | CLI HTTP/HTTPS/FTP clients for downloading files, testing APIs, and crafting requests. |
| **`less` / `man-db`** | Optional | Pager for reading large outputs and manual pages (`man <tool>`). |
| **`zip` / `unzip`** | Optional | Archiving and extracting `.zip` bundles. |

### 6.2 Networking & Pentesting Baseline

| Tool / Package | Type | Purpose & How It Helps |
| :--- | :--- | :--- |
| **`nmap`** | Core | Host discovery, port scanning, service/version detection, OS fingerprinting, and NSE scripting. |
| **`netcat` (`nc`)** | Core | Networking Swiss-army knife for TCP/UDP connections, banner grabbing, file transfers, and shells. |
| **`tcpdump`** | Core | CLI packet capture and live traffic analyzer for debugging and network forensics. |
| **`dnsutils` / `bind9-dnsutils`** | Core | Provides `dig` and `nslookup` for DNS enumeration (`A`, `MX`, `TXT`, zone transfers). |
| **`whois`** | Core | Queries domain and IP registration records (owner, registrar, netblocks). |
| **`traceroute`** | Core | Maps network hops between your host and a target to diagnose routing and latency. |
| **`iproute2` (`ip`, `ss`)** | Core | Modern Linux networking suite (wrapped with `netports` and `listening` aliases for `ss`). |
| **`iputils-ping` (`ping`)** | Core | ICMP reachability and round-trip latency testing. |
| **`openssl`** | Core | SSL/TLS certificate inspection, encryption, hashing, key generation, and secure socket testing. |
| **`ca-certificates`** | Core | Trusted root certificate authorities for verified TLS/HTTPS connections. |
| **`arp-scan`** | Optional | Layer-2 local subnet discovery using ARP requests. |
| **`smbclient`** | Optional | Client for enumerating and accessing Windows/Samba (SMB) file shares. |
| **`ldap-utils` (`ldapsearch`)** | Optional | Directory service query tools for Active Directory and OpenLDAP reconnaissance. |

### 6.3 Binary Analysis & Security Auditing

| Tool / Package | Type | Purpose & How It Helps |
| :--- | :--- | :--- |
| **`file`** | Optional | Identifies true file types using magic bytes rather than file extensions. |
| **`binutils`** | Optional | Binary inspection utilities (`strings`, `objdump`, `readelf`, `nm`) for reverse engineering. |
| **`xxd`** | Optional | Creates hex dumps and allows inspecting/patching binary files in hexadecimal. |
| **`gdb`** | Optional | GNU Debugger for runtime analysis, crash debugging, and binary exploitation. |
| **`acl` (`getfacl`)** | Optional | Reads POSIX Access Control Lists; used directly by `--audit` to evaluate parent-path access. |
| **`libcap2-bin` (`getcap`)** | Optional | Inspects Linux file capabilities assigned to binaries as alternatives to SUID. |
| **`debsums`** | Optional | Verifies installed package file integrity against vendor MD5 checksums. |
| **`debsecan`** | Optional *(Debian)* | Matches installed packages against the Debian Security Tracker CVE feed. |

### 6.4 Development, Compilers & Testing

| Tool / Package | Type | Purpose & How It Helps |
| :--- | :--- | :--- |
| **`git`** | Core | Version control for cloning tools, managing scripts, and tracking configs. |
| **`python3` / `python3-venv`** | Core | Python runtime and isolated virtual environments for custom tooling and automation. |
| **`python3-pip` / `pipx`** | Optional | Package management and isolated CLI app installation (PEP 668 compliant). |
| **`ruff` (`0.17.8` via `pipx`)** | Pinned | Fast Python linter and code formatter. |
| **`pytest` (`9.2.0` via `pipx`)** | Pinned | Testing framework for writing and running Python unit/integration tests. |
| **`gcc` / `g++` / `make` / `build-essential`** | Optional | C/C++ compilers and build toolchain for compiling exploits and tools from source. |
| **`nodejs` / `npm`** | Optional | JavaScript runtime and package manager *(skipped if `node` is already installed to avoid conflicts)*. |
| **`golang-go`** | Optional | Go compiler required to build many modern offensive/defensive security tools. |
| **`shellcheck`** | Optional | Static analyzer that catches bugs and security pitfalls in Bash/Shell scripts. |
| **`shfmt`** | Optional | Automatic shell script formatter for clean, consistent style. |

### 6.5 Zsh Framework & Pinned Plugins

| Component | Purpose |
| :--- | :--- |
| **Oh My Zsh** | Core framework managing Zsh configuration, themes, and plugins *(pinned commit)*. |
| **Powerlevel10k** | Fast, clean 256-color prompt showing OS icon, `user@host`, path, Git status, exit code, execution time, timestamp, and `[LAB:<target>]`. |
| **`zsh-autosuggestions`** | Suggests commands inline from your history as you type *(accept with `→`)*. |
| **`zsh-syntax-highlighting`** | Highlights commands in real time (green = valid, red = typo/missing). |
| **`git` (plugin)** | Handy Git aliases (`gst`, `ga`, `gc`, `gp`, etc.). |

### 6.6 Project Directory Layout

Created automatically under your home directory:

```text
~/Projects/
├── Bash/
├── C/
├── CPP/
├── Go/
├── JavaScript/
├── Pentest-Tools/
│   └── sessions/          # Isolated lab-start workspaces live here
└── Python/
    └── .venv/             # Ready-to-use Python virtual environment
```

---

## 7. Local Security Audit (`--audit`)

```bash
bash SecOps-Zsh-v3.sh --audit
```

A strictly **read-only** configuration audit checking:

* **Protected System Files:** Owner, group, and mode of `/etc/passwd`, `/etc/group`, `/etc/shadow`, `/etc/gshadow`, `/etc/sudoers`, `/etc/sudoers.d/*`, `/etc/ld.so.preload`, `/etc/ld.so.conf`, and SSH host keys/config.
* **Sudo Policy:** Syntax validation via `visudo -c` and detection of non-interactive `NOPASSWD` rules.
* **Privileged Groups & Sockets:** Membership in `docker`, `lxd`, and `disk`, plus live writability checks on `/run/docker.sock` and `/run/podman/podman.sock`.
* **Home, Startup Files & `PATH`:** Ownership and permissions on `$HOME`, `.zshrc`, `.p10k.zsh`, `.zshenv`, `.bashrc`, `.profile`, deduplicated `PATH` entries, and world-writable directories without sticky bits—verifying the **full parent directory chain** and POSIX ACLs.
* **SUID/SGID & Capabilities:** Scans standard executable directories for risky SUID/SGID files and Linux file capabilities (`getcap`).
* **Scheduled Tasks & Services:** Audits `cron.*`, `/var/spool/cron` (respecting valid per-user crontabs), `systemd`, `profile.d`, `pam.d`, and `ld.so.conf.d`.

---

## 8. Permission Remediation (`--fix-permissions`)

```bash
bash SecOps-Zsh-v3.sh --fix-permissions
```

* Displays a full preview before touching any file (`[FIX] path owner:group mode -> expected`).
* **Tighten-only policy:** Computes `current & baseline`, removing excessive permissions without ever granting new ones.
* Skips symlinks and non-regular files, re-validating every target right before applying changes.
* Creates private (`0600`) backups of `.zshrc` and `.p10k.zsh` before securing them.
* Runs `visudo -c` afterward to confirm `sudoers` remains valid.

---

## 9. Package & Update Audit (`--audit-packages` & `--update`)

```bash
# Read-only package, integrity, and APT source audit
bash SecOps-Zsh-v3.sh --audit-packages

# Preview and apply APT upgrades + pinned pipx tools
bash SecOps-Zsh-v3.sh --update
```

`--audit-packages` checks:

* Total installed (`dpkg`) and upgradable (`apt`) packages.
* Altered package files via `debsums -c` (if installed).
* Known CVEs via `debsecan` (on Debian hosts).
* Plaintext `http://` APT repositories in `sources.list` and `sources.list.d/*` (including deb822 `URIs:` lines).

---

## 10. Zsh Environment & Lab Session Helpers (`lab-*`)

### 10.1 Built-in Aliases

| Alias | Command | Description |
| :--- | :--- | :--- |
| `ll` / `la` / `l` | `ls -lah` / `ls -A` / `ls -CF` | Colorized directory listings. |
| `bcat` | `bat --paging=never --style=numbers,changes,header` | Syntax-highlighted file viewer. |
| `netports` | `sudo ss -tulpn` | Show all TCP/UDP listening sockets and processes. |
| `listening` | `sudo ss -ltnp` | Show listening TCP sockets and processes. |
| `now` | `date "+%d-%m-%Y %H:%M:%S"` | Print formatted current date and time. |

### 10.2 Lab Session Helpers (`lab-*`)

| Command | Purpose |
| :--- | :--- |
| `lab-start <target>` | Creates `~/Projects/Pentest-Tools/sessions/<target>/{evidence,logs,scans,notes}` (`0700`), enables `umask 077`, sets `[LAB:<target>]` in the prompt, and records history start. |
| `lab-note` | Opens a timestamped private note file (`0600`) inside `notes/` with `$EDITOR`. |
| `lab-log` | Exports commands run since `lab-start` (excluding `lab-*`) to a private file (`0600`) inside `logs/`. |
| `lab-status` | Displays the active target, start time, workspace directory, and account. |
| `lab-end` | Closes the session, restores your original `umask`, and resets the prompt. |
| `labcd` / `labscan` / `labnotes` / `labevidence` / `lablogs` | Instant navigation shortcuts inside the active session directory. |

### 10.3 Example Engagement Workflow

```zsh
# 1. Start an isolated session for a target
lab-start dc01-ad

# 2. Move into scans/ and run reconnaissance
labscan
nmap -sC -sV -oA initial 10.10.10.10

# 3. Take timestamped engagement notes
lab-note

# 4. Export session command history for reporting
lab-log

# 5. Check status or close the session cleanly
lab-status
lab-end
```

---

## 11. Wave Terminal Integration

If `wsh` and `~/.config/waveterm` are detected, the installer automatically:

* Creates private backups of `settings.json` and `termthemes.json`.
* Adds the **`secops-zsh`** terminal theme via atomic JSON writes.
* Configures Zsh as the default shell path, transparency `0.45`, font size `14`, and a blinking `bar` cursor.

---

## 12. Troubleshooting

* **`lab-start: command not found`:**
  * Confirm you are inside `zsh` and not `bash` (`echo $SHELL` or run `zsh`).
  * Reload your configuration with `source ~/.zshrc` or open a new terminal.
* **Powerlevel10k icons appear as boxes:**
  * Install a **Nerd Font** (e.g., *MesloLGS NF* or *JetBrainsMono Nerd Font*) and select it in your terminal emulator.
* **`lab-start` rejects the target name:**
  * Target names may contain only letters, digits, dots (`.`), underscores (`_`), and hyphens (`-`), and cannot be `.` or `..`.

---

## 13. Rollback & Uninstallation

* Private backups (`0600`) are saved before modifying existing files:
  * `~/.zshrc.backup-<TIMESTAMP>`
  * `~/.p10k.zsh.backup-<TIMESTAMP>`
  * `/root/.zshrc.backup-<TIMESTAMP>` *(when using `--with-root`)*
* To switch your default login shell back to `bash`:

  ```bash
  sudo chsh -s /bin/bash "$USER"
  ```
