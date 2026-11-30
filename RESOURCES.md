# Resources

Free books and references for hardening Linux servers.

## Free Books
- [The Linux Command Line](./books/the-linux-command-line.pdf): free book by William Shotts. If you're new to the command line, start here. Newer editions are on the [author's site](https://linuxcommand.sourceforge.io/tlcl.php)

## Hardening Standards
- [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks): the standard this series follows. Free PDF for your OS after registering
- [DISA STIGs](https://public.cyber.mil/stigs/): the US government standard, stricter than CIS

## Red Hat Documentation
- [Security hardening, RHEL 10](https://docs.redhat.com/documentation/en-us/red_hat_enterprise_linux/10/html-single/security_hardening): Red Hat's own hardening guide
- [RHEL 10 documentation](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/): everything else, including SELinux, firewalld and auditd

## Built Into Every System
- `man <command>`: the manual for a command
- `man -k <keyword>`: search all manuals for a keyword
- `man 5 sshd_config`, `man 5 auditd.conf`, `man 8 sysctl`: the manuals for the config files in this series
