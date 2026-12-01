# 08 - auditd

▶ [Watch the video](https://youtu.be/iItty_ECuW4)

Record who changed what on your server, and when. Watch the files we hardened in this series, lock the rules so nobody can change them, then catch a change and find out who made it.

## 1. Is auditd running?

The kernel has an audit system built in. It creates an event every time something matches a rule, and `auditd` writes those events to `/var/log/audit/audit.log`.

```bash
sudo systemctl status auditd                        # active (running)
sudo systemctl enable --now auditd                  # only if it isn't running
sudo auditctl -l                                    # No rules
```

## 2. The rules file

Rules that survive a reboot go in a file in `/etc/audit/rules.d`.

```bash
sudo curl -o /etc/audit/rules.d/99-hardening.rules https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/08-auditd/files/99-hardening.rules
sudo cat /etc/audit/rules.d/99-hardening.rules
```

Take the first line of [the file](./files/99-hardening.rules), `-w /etc/passwd -p wa -k identity`:

| Part | Meaning |
|------|---------|
| `-w /etc/passwd` | Watch this file or directory |
| `-p wa` | Report writes (`w`) and attribute changes (`a`), like permissions or owner |
| `-k identity` | Tag it `identity`, so you can search for it later |

Each section of the file is labelled with the episode it protects, so if anyone undoes the hardening, it's logged.

Two lines are different:

| Line | Meaning |
|------|---------|
| `-a always,exit -F arch=b64 -S init_module,finit_module,delete_module -k modules` | Watches the system calls that load and unload kernel modules, not a file. It catches any tool, even one an attacker brings in |
| `-e 2` | Locks the rules. Nobody can change them, not even root, until the server reboots. Must be the last line |

> While you're still testing your rules, leave `-e 2` out. Add it once they're right. Once it's loaded, the only way to change the rules is to edit the file and reboot.

## 3. Load and lock the rules

```bash
sudo augenrules --load
sudo auditctl -l                                    # every rule from the file
sudo auditctl -s                                    # enabled 2: locked
sudo auditctl -D                                    # Operation not permitted, even as root
```

`augenrules` joins every file in `/etc/audit/rules.d` into one and loads it.

## 4. Catch a change, and find out who did it

> If you made `/etc/passwd` immutable in episode 5, remove that first with `sudo chattr -i /etc/passwd /etc/shadow /etc/group`, or `useradd` fails, even as root.

```bash
sudo useradd audittest
sudo ausearch -k identity -ts recent -i
sudo userdel -r audittest
```

`-ts recent` means the last ten minutes (`today`, `this-week` or a date also work). `-i` shows names instead of numbers. In each event:

| Field | Meaning |
|-------|---------|
| `exe` | The program, here `useradd` |
| `name` | The file it changed, here `/etc/passwd` |
| `uid` | Who it ran as: `root`, because of sudo |
| `auid` | Who logged in. It doesn't change when you use `sudo` or `su`, so you know who really did it |

## 5. Reports

```bash
sudo aureport --login                               # every login: who, when, from where, and whether it worked
sudo aureport --key --summary                       # events counted by tag
```

## Check

```bash
curl -O https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/08-auditd/check.sh
sudo bash check.sh
```
