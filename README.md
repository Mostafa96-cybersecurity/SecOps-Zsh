SecOps-Zsh User Guide
SecOps-Zsh.sh • December 25, 2026 • Original project by Scorpion.Mostafa (MIT license)
1. What the tool does
The script sets up a Zsh environment for lab and security work: a Powerlevel10k prompt, plugins, networking and development tools, lab session commands, and a local security configuration audit.
Testing limits: tested on Ubuntu 24.04 in an isolated environment. Kali, Parrot and Debian have not been tested. Use it on a VM, not on a production server.
Start here: step by step from zero
Follow these steps in order if you are new to Linux. Type each command in the terminal and press Enter. Lines starting with # are explanations.
Repository: github.com/Mostafa96-cybersecurity/SecOps-Zsh
Step 1: Prepare a practice machine
1.  Use a virtual machine (for example VirtualBox or VMware) with Ubuntu, Kali, Parrot or Debian.
2.  Make sure it has internet access.
3.  Take a snapshot. It lets you return the machine to how it was if something goes wrong.
Step 2: Open the terminal and check your system
Press Ctrl+Alt+T on most desktops, or open Terminal from the applications menu.
cat /etc/os-release      # your distribution and version
whoami                   # your username; it should not be root
sudo -v                  # checks that you can use sudo
When sudo asks for your password, nothing appears as you type. This is normal. If it says you are not in the sudoers file, ask the machine’s administrator for access.
Step 3: Install Git
Git downloads the project from GitHub.
sudo apt-get update
sudo apt-get install -y git python3
Step 4: Download the project
cd ~
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
cd SecOps-Zsh
ls                       # you should see SecOps-Zsh.sh
If it says the folder already exists, run cd ~/SecOps-Zsh and then git pull to get the latest version.
Step 5: Look before you run
less SecOps-Zsh.sh       # read the script; press q to quit
bash SecOps-Zsh.sh --help
bash SecOps-Zsh.sh --audit
--audit only reads and reports. It changes nothing.
Step 6: Install
bash SecOps-Zsh.sh
• Do not write sudo before bash. The script asks for your password when it needs it.
• It downloads many packages, so wait until it finishes.
• Success ends with Done. Close and reopen the terminal session. followed by an audit report.
• To also configure the root account, use bash SecOps-Zsh.sh --with-root instead.
Step 7: If it stops with an error
If you see Existing Oh My Zsh is not at the approved commit, you already have another version. Move it aside and run the script again:
mv ~/.oh-my-zsh ~/.oh-my-zsh.old
bash SecOps-Zsh.sh
If you use --with-root and root also has Oh My Zsh, move it too:
sudo mv /root/.oh-my-zsh /root/.oh-my-zsh.old
For any other error, copy the last 20 lines of the output when you ask for help. Remove passwords or private details first.
Step 8: Restart and check
Log out of the machine and log in again, then open the terminal.
echo $SHELL              # should end with zsh
zsh --version
nmap --version
ruff --version
If the prompt shows squares instead of icons, install a Nerd Font such as MesloLGS NF, then select it in the terminal’s preferences.
Step 9: Your first lab session
This practice scans your own machine only (127.0.0.1).
lab-start practice       # create and enter the session
lab-status               # confirm it is active
labscan                  # go to the scans folder
nmap -oN first-scan.txt 127.0.0.1
less first-scan.txt      # press q to quit
lab-note                 # write; Ctrl+O, Enter, Ctrl+X
lab-log                  # save the commands you typed
lab-end                  # close the session
lab-note uses the nano editor. If it is missing, run sudo apt-get install -y nano.
The rest of this guide explains every command and tool in more detail.
2. Installation
Requirements: an APT-based distribution, a regular user with sudo, internet access and python3.
# Take a VM snapshot first
bash SecOps-Zsh.sh
• Run it without sudo.
• When it finishes, close the session and open a new one.
• If icons show as boxes, select a Nerd Font in your terminal settings.
• If your existing Oh My Zsh is at a different version, the script stops.
• If node is already installed, it skips Node and npm.
What changes on your machine
• ~/.zshrc and ~/.p10k.zsh are replaced. The old files are kept with a .backup- timestamp suffix.
• Your default shell becomes Zsh.
• A ~/Projects folder is created with Bash, C, CPP, Go, JavaScript, Pentest-Tools and Python (with .venv).
• Root settings are not changed unless you use --with-root.
3. Script commands
Command	Purpose
bash SecOps-Zsh.sh	Full installation followed by an audit
--with-root	Install for your user and for root
--audit	Security configuration audit, read-only
--audit-packages	Check package updates and integrity
--fix-permissions	Preview permission fixes and ask before applying
--update	Preview APT upgrades and ask before applying
--help	Show help
Reading audit results
• PASS: the item matches what is expected.
• HIGH RISK: a problem that needs prompt review.
• REVIEW: not necessarily a problem; check it yourself.
• INFO: information only.
This is a basic audit, not a replacement for Lynis or a CIS benchmark.
bash SecOps-Zsh.sh --audit | tee audit.txt
The report contains details about your machine, so review it before sharing.
4. Lab session commands
Command	Purpose
lab-start <name>	Start a session and create its folders
lab-status	Show the target, start time and workspace
lab-note	Open a new note in the editor
lab-log	Save the session’s commands (without output)
lab-end	End the session
labcd	Go to the session folder
labscan / labnotes / labevidence / lablogs	Go to a subfolder
Target names may contain only letters, digits, ., _ and -. The default editor is nano.
Full session example
lab-start htb-box1
labscan
nmap -sV -oN initial.txt 10.10.11.24
lab-note
lab-log
lab-end
Files are saved in ~/Projects/Pentest-Tools/sessions/<name>/. Review any log before sharing it, because it may contain passwords.
Only scan systems you have explicit permission to test.
5. Terminal shortcuts
Shortcut	Purpose
ll / la / l	List files
bcat file	View a file with colors and line numbers
netports	All open ports (TCP and UDP)
listening	Listening TCP ports
now	Date and time
Right arrow	Accept the auto-suggestion
Ctrl+R	Search history (with fzf)
Ctrl+T	Pick a file (with fzf)
Alt+C	Jump to a folder (with fzf)
z name	Go to a folder you visited before
Git shortcuts: gst status, ga add, gcmsg "msg" commit, gco checkout, gd diff, gl pull, gp push.
A command that starts with a space is not saved in history.
6. Networking and security tools
Replace target and example.com with a target you are allowed to test.
nmap: port scanning
nmap target                    # top 1000 ports
nmap -sV -sC target            # versions and default scripts
nmap -p- target                # all ports
nmap -sn 192.168.1.0/24        # live hosts
nmap -oN out.txt target        # save output
netcat: raw connections
nc -zv target 80               # is the port open
nc -lvnp 9001                  # listen (in the lab)
tcpdump: traffic capture
sudo tcpdump -D                       # available interfaces
sudo tcpdump -i eth0 -nn port 80
sudo tcpdump -i eth0 -w cap.pcap
sudo tcpdump -r cap.pcap -nn
DNS, whois and routing
dig example.com
dig example.com MX +short
dig -x 8.8.8.8
whois example.com
traceroute example.com
ping -c 4 example.com
ip a                           # interface addresses
ip r                           # routes
ss -tulpn
openssl
openssl s_client -connect example.com:443 -servername example.com </dev/null
openssl rand -hex 32
openssl dgst -sha256 file
arp-scan, SMB and LDAP
sudo arp-scan --localnet
smbclient -L //target -N
smbclient //target/share -U user
ldapsearch -x -H ldap://target -s base namingcontexts
File and permission inspection
file sample
strings -n 8 sample | less
xxd sample | head
readelf -h sample
objdump -d sample | less
getfacl file
getcap -r /usr/bin 2>/dev/null
sudo debsums -c                # changed package files
debsecan is installed on Debian only:
debsecan --format detail
7. Development tools
Python, pipx, Ruff and Pytest
cd ~/Projects/Python
source .venv/bin/activate
pip install requests
deactivate

pipx list
ruff check .
ruff format .
pytest -v
C, C++, GDB and make
gcc -Wall -g app.c -o app
g++ -Wall -g app.cpp -o app
make
gdb ./app        # break main, run, next, bt, quit
Go and Node
go mod init demo
go run .
go build
node app.js
npm init -y
npm install <package>
Checking Bash scripts
shellcheck script.sh
shfmt -d script.sh             # show the diff
shfmt -w script.sh             # apply formatting
8. Utilities
tmux
tmux new -s lab
tmux ls
tmux attach -t lab
The prefix key is Ctrl+B, followed by: % vertical split, " horizontal split, arrows to move, c new window, d detach and keep the session running.
ripgrep, fzf and jq
rg "password" .
rg -i error /var/log/syslog
cat data.json | jq .
jq -r '.items[].name' data.json
ls | fzf
Download, compress and view
curl -I https://example.com
wget https://example.com/file
zip -r out.zip folder/
unzip out.zip -d dest/
tree -L 2
less file
man nmap
btop            # or htop
Some tools are optional. If your distribution’s repositories don’t have one, the script skips it.
9. Installed tools in detail
Sections 6 to 8 are the quick cheat sheet. This section explains each tool. Practice only on your own machines or lab targets.
Shell and prompt
Zsh is the shell. Oh My Zsh manages its configuration and plugins. Powerlevel10k draws the prompt: OS icon, user@host, folder, Git branch, exit status, command duration and time.
• zsh-autosuggestions shows a grey suggestion from your history. Press the right arrow to accept it.
• zsh-syntax-highlighting colors the command as you type. Red usually means the command was not found.
exec zsh                 # restart the shell
source ~/.zshrc          # reload settings
history | tail -20       # recent commands
which nmap               # where a command lives
Finding and navigating
fzf is an interactive fuzzy filter. Type part of a word, move with the arrows, press Enter.
vim "$(fzf)"            # needs vim; or: nano "$(fzf)"
ps aux | fzf             # search processes
zoxide remembers folders you visit.
z pentest                # jump to the best match
zi                       # choose interactively
ripgrep (rg) searches text inside files, recursively.
rg -n "TODO" ~/Projects       # with line numbers
rg -l "api_key" .             # file names only
rg -t py "import os"          # Python files only
rg -C 3 "error" app.log       # 3 lines of context
jq reads and filters JSON.
curl -s https://api.github.com/repos/ohmyzsh/ohmyzsh | jq '.stargazers_count'
jq 'keys' data.json
jq '.users[] | select(.active == true) | .name' data.json
tree, less and bat show folders and files.
tree -a -L 2             # include hidden files, 2 levels
less +F app.log          # follow a log; Ctrl+C then q
bcat script.sh           # colored view
In less, use /word to search, n for the next match and q to quit.
Transfer and archives
curl -I https://example.com                  # headers only
curl -L -o file.zip https://example.com/f    # follow redirects, save
curl -X POST -d 'a=1' http://localhost:8000  # send data
wget -c https://example.com/big.iso          # resume a download
zip -r backup.zip project/
unzip -l backup.zip                          # list without extracting
unzip backup.zip -d restored/
System monitoring
btop (or htop) shows CPU, memory and processes. Press q to quit. tmux keeps a session running after you disconnect.
tmux new -s scan         # start, run a long job
# Ctrl+B then d          # detach
tmux attach -t scan      # come back
tmux kill-session -t scan
Network diagnosis
Tool	Question it answers
ping	Is the host reachable?
traceroute	Which path do packets take?
dig	What do the DNS records say?
whois	Who registered the domain?
ip	What are my addresses and routes?
ss	What is listening on this machine?
ip -br a                       # short address list
ip route get 8.8.8.8           # which route is used
dig @1.1.1.1 example.com A     # ask a specific resolver
dig +trace example.com         # follow delegation
sudo ss -tulpn | rg ':80'      # who uses port 80
nmap in detail
Option	Meaning
-sn	Host discovery only
-sV	Detect service versions
-sC	Run default scripts
-p 22,80	Only these ports
-Pn	Skip the ping check
-oA name	Save in all main formats
Port states: open means a service answers, closed means none does, filtered means something such as a firewall blocks the check.
nmap -sn 192.168.56.0/24
nmap -p- -oA all-ports 192.168.56.10
nmap -sV -sC -p 22,80 -oA services 192.168.56.10
netcat in detail
Sends and receives raw data over TCP or UDP.
nc -lvnp 9001                   # terminal 1: listen
nc 127.0.0.1 9001               # terminal 2: connect and type
nc -lvnp 9001 > received.txt    # receive a file
nc 192.168.56.10 9001 < send.txt
The traffic is not encrypted.
tcpdump in detail
Option	Meaning
-i	Interface
-nn	Do not resolve names or ports
-c 50	Stop after 50 packets
-A	Show payload as text
-w / -r	Write or read a capture file
sudo tcpdump -i any -nn -c 20 'host 192.168.56.10'
sudo tcpdump -i any -nn 'tcp port 80' -A
sudo tcpdump -i any -nn 'udp port 53'
Local network, SMB and LDAP
arp-scan finds devices on your own network segment. smbclient works with Windows or Samba shares. ldapsearch queries a directory server.
sudo arp-scan -I eth0 --localnet
smbclient -L //192.168.56.10 -U labuser
smbclient //192.168.56.10/share -U labuser   # then: ls, get, put, exit
ldapsearch -x -H ldap://192.168.56.10 -D 'cn=admin,dc=lab,dc=local' -W -b 'dc=lab,dc=local' '(objectClass=person)' cn
openssl in detail
# certificate dates and issuer
openssl s_client -connect example.com:443 -servername example.com </dev/null 2>/dev/null | openssl x509 -noout -dates -issuer
sha256sum file                                  # file checksum
openssl enc -aes-256-cbc -pbkdf2 -in a.txt -out a.enc
openssl enc -d -aes-256-cbc -pbkdf2 -in a.enc -out a.txt
Binary and file inspection
Tool	Use
file	Identify the real file type
strings	Extract readable text
xxd	Hex dump
readelf	ELF headers and sections
objdump	Disassembly
gdb	Debugger
file /bin/ls
strings -n 10 /bin/ls | head
xxd -l 64 /bin/ls
readelf -S /bin/ls
objdump -d -M intel /bin/ls | less
Basic gdb commands: break main, run, next, step, print x, bt, info registers, continue, quit.
Permissions and integrity
ls -l file
chmod 600 secret.txt           # owner read and write only
getfacl file
setfacl -m u:labuser:r file    # grant one user read access
getcap -r /usr/bin 2>/dev/null
sudo debsums -s                # report only problems
debsecan (Debian only) lists known vulnerabilities for installed packages.
Compilers and languages
build-essential provides gcc, g++ and make.
printf '#include <stdio.h>\nint main(){puts("hi");}\n' > hi.c
gcc -Wall -Wextra -g hi.c -o hi && ./hi
Python: use a virtual environment for libraries and pipx for command-line tools.
python3 -m venv .venv && source .venv/bin/activate
pip install requests
pip freeze > requirements.txt
deactivate
pipx list
Ruff checks and formats Python. Pytest runs tests in files named test_*.py.
ruff check . --fix
ruff format .
printf 'def test_add():\n    assert 1 + 1 == 2\n' > test_add.py
pytest -v
Go, Node.js and npm:
go fmt ./... && go test ./...
node -v && npm -v
npm run                        # list project scripts
ShellCheck finds mistakes in shell scripts. shfmt formats them.
shellcheck -S warning script.sh
shfmt -i 2 -d script.sh
Getting help for any command
man nmap
nmap --help | less
10. Troubleshooting and rollback
Problem	Solution
command not found for ruff or pytest	Make sure ~/.local/bin is in PATH and open a new terminal
Icons show as boxes	Install a Nerd Font
gitstatus error	Run GITSTATUS_LOG_LEVEL=DEBUG zsh to see the cause
The script stopped	Read the last ERROR line, fix the cause and run it again
Restoring your old settings
There is no automatic uninstall. Restore manually:
ls -a ~ | grep backup-
cp ~/.zshrc.backup-<STAMP> ~/.zshrc
chsh -s /bin/bash
If you used --with-root:
sudo chsh -s /bin/bash root
sudo ls -a /root | grep backup-
Installed tools remain on the system. For a complete rollback, use the snapshot.
