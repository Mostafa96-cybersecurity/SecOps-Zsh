# SecOps-Zsh

A Zsh environment for lab and security work on APT-based Linux: a Powerlevel10k prompt, plugins, networking and development tools, lab session commands and a local security configuration audit.

> **Testing status:** tested on Ubuntu 24.04 in an isolated environment. Kali, Parrot and Debian have not been tested. Use it on a virtual machine, not on a production server.

## Contents

- [Quick start](#quick-start)
- [Beginner guide](#beginner-guide)
- [What changes on your machine](#what-changes-on-your-machine)
- [Script options](#script-options)
- [Lab sessions](#lab-sessions)
- [Terminal shortcuts](#terminal-shortcuts)
- [Tools reference](#tools-reference)
- [Troubleshooting](#troubleshooting)
- [Restoring your old settings](#restoring-your-old-settings)
- [License](#license)

## Quick start

```bash
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
cd SecOps-Zsh
bash SecOps-Zsh.sh
```

Run it as a regular user with `sudo` rights, **not** with `sudo bash`.

## Beginner guide

Type each command and press Enter. Text after `#` is an explanation.

### 1. Prepare a practice machine

Use a virtual machine (VirtualBox or VMware) with internet access, then take a **snapshot** so you can return to the current state.

### 2. Check your system

Open the terminal (`Ctrl+Alt+T` on most desktops).

```bash
cat /etc/os-release      # distribution and version
whoami                   # should not be root
sudo -v                  # checks that you can use sudo
```

Nothing appears while you type a password. This is normal.

### 3. Install Git

```bash
sudo apt-get update
sudo apt-get install -y git python3
```

### 4. Download the project

```bash
cd ~
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
cd SecOps-Zsh
ls                       # you should see SecOps-Zsh.sh
```

Already downloaded? Run `cd ~/SecOps-Zsh && git pull`.

### 5. Look before you run

```bash
less SecOps-Zsh.sh       # press q to quit
bash SecOps-Zsh.sh --help
bash SecOps-Zsh.sh --audit   # read-only, changes nothing
```

### 6. Install

```bash
bash SecOps-Zsh.sh               # your user only
bash SecOps-Zsh.sh --with-root   # or: your user and root
```

Wait for `Done. Close and reopen the terminal session.` followed by an audit report.

### 7. Restart and check

Log out, log in again and open the terminal.

```bash
echo $SHELL              # should end with zsh
nmap --version
ruff --version
```

If icons show as squares, install a Nerd Font such as **MesloLGS NF** and select it in the terminal preferences.

### 8. Your first lab session

This scans your own machine only.

```bash
lab-start practice
lab-status
labscan
nmap -oN first-scan.txt 127.0.0.1
less first-scan.txt      # q to quit
lab-note                 # Ctrl+O, Enter, Ctrl+X to save and exit
lab-log
lab-end
```

`lab-note` uses `nano`. If it is missing: `sudo apt-get install -y nano`.

## What changes on your machine

- `~/.zshrc` and `~/.p10k.zsh` are replaced. Old files are kept with a `.backup-<timestamp>` suffix.
- Your default shell becomes Zsh.
- `~/Projects` is created with Bash, C, CPP, Go, JavaScript, Pentest-Tools and Python (with `.venv`).
- Root is **not** changed unless you use `--with-root`.
- If `node` is already installed, Node and npm are skipped.

## Script options

| Command | Purpose |
|---|---|
| `bash SecOps-Zsh.sh` | Install, then audit |
| `--with-root` | Install for your user and root |
| `--audit` | Security configuration audit, read-only |
| `--audit-packages` | Check package updates and integrity |
| `--fix-permissions` | Preview permission fixes and ask first |
| `--update` | Preview APT upgrades and ask first |
| `--help` | Show help |

Audit results: **PASS** matches the expected setting, **HIGH RISK** needs prompt review, **REVIEW** needs your judgement, **INFO** is information only. This is a basic audit, not a replacement for Lynis or a CIS benchmark.

```bash
bash SecOps-Zsh.sh --audit | tee audit.txt   # review before sharing
```

## Lab sessions

| Command | Purpose |
|---|---|
| `lab-start <name>` | Start a session and create its folders |
| `lab-status` | Show target, start time and workspace |
| `lab-note` | Open a new note |
| `lab-log` | Save the session's commands (without output) |
| `lab-end` | End the session |
| `labcd` | Go to the session folder |
| `labscan` `labnotes` `labevidence` `lablogs` | Go to a subfolder |

Names may contain letters, digits, `.`, `_` and `-`. Files are saved in `~/Projects/Pentest-Tools/sessions/<name>/`. Logs may contain passwords, so review them before sharing.

**Only scan systems you have explicit permission to test.**

## Terminal shortcuts

| Shortcut | Purpose |
|---|---|
| `ll` `la` `l` | List files |
| `bcat file` | View a file with colors |
| `netports` / `listening` | Open and listening ports |
| `now` | Date and time |
| Right arrow | Accept the suggestion |
| `Ctrl+R` / `Ctrl+T` / `Alt+C` | fzf: history, file, folder |
| `z name` / `zi` | Jump to a visited folder |
| `gst` `ga` `gcmsg` `gco` `gd` `gl` `gp` | Git: status, add, commit, checkout, diff, pull, push |

A command starting with a space is not saved in history.

## Tools reference

Some tools are optional and are skipped if your repositories do not have them.

### Searching and data

```bash
rg -n "TODO" .                 # search text, with line numbers
rg -l "api_key" .              # file names only
jq 'keys' data.json            # read JSON
ps aux | fzf                   # fuzzy filter
tree -a -L 2                   # folder tree
less +F app.log                # follow a log
```

### Transfer and archives

```bash
curl -I https://example.com    # headers only
curl -L -o f.zip URL           # download
wget -c URL                    # resume a download
zip -r backup.zip project/
unzip backup.zip -d restored/
```

### tmux and monitoring

```bash
tmux new -s lab                # Ctrl+B then d to detach
tmux attach -t lab
btop                           # or htop; q to quit
```

Inside tmux, after `Ctrl+B`: `%` vertical split, `"` horizontal split, arrows to move, `c` new window.

### Network diagnosis

```bash
ip -br a                       # addresses
ip r                           # routes
ping -c 4 example.com
traceroute example.com
dig example.com MX +short
dig @1.1.1.1 example.com A
whois example.com
sudo ss -tulpn                 # listening services
```

### nmap

```bash
nmap -sn 192.168.56.0/24             # live hosts
nmap -p- -oA all 192.168.56.10       # all ports, save output
nmap -sV -sC -p 22,80 192.168.56.10  # versions and default scripts
```

`-Pn` skips the ping check. **open**: a service answers. **closed**: none does. **filtered**: the check is blocked.

### netcat

```bash
nc -zv 192.168.56.10 80        # test a port
nc -lvnp 9001                  # listen
nc 127.0.0.1 9001              # connect (not encrypted)
```

### tcpdump

```bash
sudo tcpdump -D                              # interfaces
sudo tcpdump -i any -nn -c 20 'host 192.168.56.10'
sudo tcpdump -i any -nn -A 'tcp port 80'
sudo tcpdump -i any -w cap.pcap              # save
sudo tcpdump -r cap.pcap -nn                 # read
```

### arp-scan, SMB and LDAP

```bash
sudo arp-scan --localnet
smbclient -L //192.168.56.10 -U labuser
smbclient //192.168.56.10/share -U labuser
ldapsearch -x -H ldap://192.168.56.10 -s base namingcontexts
```

### openssl

```bash
openssl s_client -connect example.com:443 -servername example.com </dev/null
openssl rand -hex 32
openssl dgst -sha256 file
openssl enc -aes-256-cbc -pbkdf2 -in a.txt -out a.enc
openssl enc -d -aes-256-cbc -pbkdf2 -in a.enc -out a.txt
```

### File inspection and permissions

```bash
file sample                    # real file type
strings -n 8 sample | less
xxd sample | head              # hex dump
readelf -S sample
objdump -d -M intel sample | less
gdb ./app                      # break main, run, next, bt, quit
ls -l file && chmod 600 file
getfacl file
getcap -r /usr/bin 2>/dev/null
sudo debsums -s                # changed package files
debsecan                       # Debian only
```

### Development

```bash
gcc -Wall -g app.c -o app
g++ -Wall -g app.cpp -o app
make

cd ~/Projects/Python && source .venv/bin/activate
pip install requests
deactivate
pipx list
ruff check . && ruff format .
pytest -v

go mod init demo && go run .
node app.js
npm init -y && npm install <package>

shellcheck script.sh
shfmt -i 2 -d script.sh
```

Help for any command: `man nmap` or `nmap --help`.

## Troubleshooting

| Problem | Solution |
|---|---|
| `Existing Oh My Zsh is not at the approved commit` | `mv ~/.oh-my-zsh ~/.oh-my-zsh.old` and run again. With `--with-root`, also `sudo mv /root/.oh-my-zsh /root/.oh-my-zsh.old` |
| `ruff` or `pytest` not found | Check that `~/.local/bin` is in PATH and open a new terminal |
| Icons show as squares | Install a Nerd Font |
| `gitstatus` error | Run `GITSTATUS_LOG_LEVEL=DEBUG zsh` to see the cause |
| Script stopped | Read the last `ERROR` line, fix the cause and run again |

## Restoring your old settings

There is no automatic uninstall.

```bash
ls -a ~ | grep backup-
cp ~/.zshrc.backup-<STAMP> ~/.zshrc
chsh -s /bin/bash
```

If you used `--with-root`:

```bash
sudo chsh -s /bin/bash root
sudo ls -a /root | grep backup-
```

Installed tools remain. For a complete rollback, use your snapshot.

## License

MIT. See [LICENSE](LICENSE).
