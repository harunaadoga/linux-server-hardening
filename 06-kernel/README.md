# 06 - Kernel Hardening

▶ [Watch the video](https://youtu.be/FNEmJ43C2dk)

Harden the kernel's network and memory settings, lock the boot menu with a password, stop Ctrl+Alt+Del rebooting the server, and block kernel modules a server never needs.

## 1. Check a kernel setting

`sysctl` reads and changes kernel settings while the system is running.

```bash
sysctl net.ipv4.conf.all.send_redirects             # 1: this server sends ICMP redirects
```

A redirect tells other machines to send their traffic a different way. That's a router's job, not a server's.

## 2. The hardening file

A change made with `sysctl` is lost on reboot. Settings in a file in `/etc/sysctl.d` are applied at every boot.

```bash
sudo curl -o /etc/sysctl.d/99-hardening.conf https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/06-kernel/files/99-hardening.conf
cat /etc/sysctl.d/99-hardening.conf
sudo sysctl --system
sysctl net.ipv4.conf.all.send_redirects net.ipv4.conf.all.secure_redirects   # both 0
```

What [the file](./files/99-hardening.conf) sets:

| Setting | Meaning |
|---------|---------|
| `accept_redirects = 0` | Don't accept redirects. An attacker can use fake ones to route your traffic through their machine |
| `send_redirects = 0` | Don't send redirects. This server isn't a router |
| `secure_redirects = 0` | Don't trust redirects even from known routers |
| `accept_source_route = 0` | A sender can't choose the path a packet takes, for example around your firewall |
| `rp_filter = 1` | Drop packets with fake source addresses |
| `icmp_echo_ignore_broadcasts = 1` | Ignore broadcast pings, so the server can't be used to flood someone |
| `icmp_ignore_bogus_error_responses = 1` | Ignore bogus ICMP error messages |
| `log_martians = 1` | Log packets with impossible addresses |
| `tcp_syncookies = 1` | Protect against SYN floods, thousands of half-finished connections |
| `kernel.randomize_va_space = 2` | Load programs at random places in memory, so attackers can't guess where to aim |
| `fs.suid_dumpable = 0` | Programs that run as root never write their memory to disk when they crash |
| `kernel.dmesg_restrict = 1` | Only root can read the kernel's log messages |
| `kernel.kptr_restrict = 2` | Hide kernel memory addresses, even from root |

> CIS also asks for `net.ipv4.ip_forward = 0`. It's in the file but commented out, because servers that run containers need forwarding. If your server doesn't run containers and isn't a router, remove the `#` and run `sudo sysctl --system` again.

## 3. A password on the boot menu

Without one, anyone at the console can press `e` at the GRUB menu, add `init=/bin/bash`, and get a root shell with no password.

```bash
sudo grub2-setpassword
sudo cat /boot/grub2/user.cfg                       # a hash, not the password
```

It's only asked for when someone tries to edit the boot menu. The server still boots on its own. Keep it somewhere safe: lose it, and recovery needs boot media.

## 4. Stop Ctrl+Alt+Del rebooting the server

```bash
sudo systemctl mask ctrl-alt-del.target
systemctl is-enabled ctrl-alt-del.target            # masked
```

If mask fails with `already exists and is a symlink to /usr/lib/systemd/system/reboot.target`, remove the link first, then mask:

```bash
sudo rm /etc/systemd/system/ctrl-alt-del.target
sudo systemctl mask ctrl-alt-del.target
```

## 5. Block kernel modules a server never needs

Old filesystems and rarely used network protocols are where security bugs hide.

```bash
sudo curl -o /etc/modprobe.d/hardening.conf https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/06-kernel/files/hardening.conf
cat /etc/modprobe.d/hardening.conf
sudo modprobe cramfs                                # Error running install command '/bin/false'
```

[The file](./files/hardening.conf) blocks `cramfs`, `squashfs` and `udf` (filesystems for embedded devices, live USB sticks and DVDs), `dccp`, `sctp` and `tipc` (network protocols almost nothing uses), and `usb-storage` (USB drives).

| Line | Meaning |
|------|---------|
| `install <module> /bin/false` | If anything tries to load it, run a command that just fails |
| `blacklist <module>` | Don't load it automatically |

> A module that's already loaded stays loaded until the next reboot. Check with `lsmod | grep sctp`.

## Extra: block core dumps (not in the video)

A core dump is a copy of a program's memory, written to disk when it crashes. It can hold passwords and keys. `fs.suid_dumpable = 0` covers programs that run as root. These two files cover everything else:

```bash
sudo curl -o /etc/security/limits.d/99-hardcoredump.conf https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/06-kernel/files/99-hardcoredump.conf
sudo mkdir -p /etc/systemd/coredump.conf.d
sudo curl -o /etc/systemd/coredump.conf.d/99-hardening.conf https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/06-kernel/files/coredump.conf
```

[The first](./files/99-hardcoredump.conf) stops core dumps for programs started from a login session. Most programs on a server are started by systemd, and their crashes go to `systemd-coredump` (check with `sysctl kernel.core_pattern`), so [the second](./files/coredump.conf) tells it to save nothing.

## Check

```bash
curl -O https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/06-kernel/check.sh
sudo bash check.sh
```
