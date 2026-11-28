# 07 - SELinux

▶ [Watch the video](https://www.youtube.com/watch?v=JH4RzaW1mBw)

SELinux limits what every program can do, even programs running as root. Keep it enforcing, and fix problems with the right label, boolean or port instead of turning it off.

## 1. Is it on?

```bash
getenforce                                          # Enforcing
sestatus                                            # enabled, enforcing, policy targeted
```

| Mode | Meaning |
|------|---------|
| Enforcing | Blocks and logs anything that isn't allowed |
| Permissive | Only logs. Nothing is blocked. Useful for troubleshooting |
| Disabled | Off |

If a server has it disabled, don't jump straight to enforcing. Set `SELINUX=permissive` in `/etc/selinux/config`, relabel every file, and reboot:

```bash
sudo vi /etc/selinux/config                         # SELINUX=permissive
sudo touch /.autorelabel
sudo reboot
```

Once everything works, set `SELINUX=enforcing` in the same file and reboot again.

## 2. Labels

SELinux puts a label on every file, program and port. The part ending in `_t` is the type, and it's the part that matters.

```bash
ls -Z /var/www/html                                 # httpd_sys_content_t: content Apache can read
ps -eZ | grep httpd                                 # httpd_t: Apache itself
sudo semanage port -l | grep http_port_t            # the only ports Apache can use
```

Normal permissions ask: is this user allowed? SELinux asks: is this program allowed to do this, to this file?

## 3. A real problem: 403 Forbidden

This needs Apache (`sudo dnf install -y httpd` and `sudo systemctl enable --now httpd`). Serve a page from a new folder outside `/var/www/html`:

```bash
sudo mkdir /webapp
echo "Hello from webapp" | sudo tee /webapp/index.html
sudo curl -o /etc/httpd/conf.d/webapp.conf https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/07-selinux/files/webapp.conf
cat /etc/httpd/conf.d/webapp.conf
sudo systemctl reload httpd
curl http://localhost/webapp/                       # 403 Forbidden
```

[The config](./files/webapp.conf) serves the `/webapp` folder at the address `/webapp`. The permissions are fine, but the label isn't:

```bash
ls -l /webapp                                       # readable by everyone
ls -Z /webapp                                       # default_t, not httpd_sys_content_t
```

Ask SELinux what it blocked. AVC is SELinux's name for a block, and `recent` means the last ten minutes:

```bash
sudo ausearch -m AVC -ts recent
```

`sealert` explains it in plain English and suggests the fix. It's in the `setroubleshoot-server` package:

```bash
sudo dnf install -y setroubleshoot-server
sudo sealert -a /var/log/audit/audit.log
```

The first suggestion is to change the label, and `httpd_sys_content_t` is in its list. The second suggests `audit2allow`, which writes a new rule allowing whatever was blocked. For a label problem, that opens up more than you need. Fix the label:

```bash
sudo semanage fcontext -a -t httpd_sys_content_t "/webapp(/.*)?"
sudo restorecon -Rv /webapp
curl http://localhost/webapp/                       # Hello from webapp
```

`semanage fcontext` saves the rule. `restorecon` applies it: `-R` for everything inside, `-v` to show what changed.

To undo the example:

```bash
sudo semanage fcontext -d "/webapp(/.*)?"
sudo rm -rf /webapp /etc/httpd/conf.d/webapp.conf
sudo systemctl reload httpd
```

## 4. Booleans and ports

Most SELinux problems need one of three fixes: the label (above), a boolean, or a port.

Booleans are on and off switches:

```bash
getsebool -a | grep httpd
sudo setsebool -P httpd_can_network_connect on      # only if your app needs to connect out
```

`-P` keeps it after a reboot.

To let Apache use a port that isn't in the `http_port_t` list, for example 8888:

```bash
sudo semanage port -a -t http_port_t -p tcp 8888
sudo semanage port -l | grep http_port_t            # 8888 is listed
sudo semanage port -d -t http_port_t -p tcp 8888    # remove it again
```

## 5. Services with no SELinux limits

```bash
ps -eZ | grep unconfined_service_t                  # should print nothing
```

Anything listed runs with no SELinux limits. Often it's third-party software with no SELinux rules. Find out what it is.

## Check

```bash
curl -O https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main/07-selinux/check.sh
sudo bash check.sh
```
