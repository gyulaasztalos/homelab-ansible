# homelab-ansible

Ansible roles and playbooks for the base layer of a homelab: Raspberry Pi 5 k3s
nodes, a Raspberry Pi running Pi-hole, a UniFi NVR used as a NAS and a UniFi
gateway. Everything above the operating system (the k3s cluster and its
workloads) is managed with GitOps elsewhere.

Each role works on its own with generic defaults; everything specific to this
homelab lives in `inventory/`. Secrets are read from 1Password at run time.

## Layout

| Path | Contents |
|---|---|
| `site.yml` | Runs the three playbooks below |
| `playbooks/linux.yml` | Pi 5 k3s nodes and the Pi-hole host |
| `playbooks/unvr.yml` | UniFi NVR as a NAS (NFS, Samba, B2 backup, SMART metrics) |
| `playbooks/udmpro.yml` | UniFi gateway, SMART metrics |
| `inventory/` | Hosts, `group_vars/all.yml` (central settings), `host_vars/` |
| `roles/` | One directory per role, each with defaults, argument specs and a Molecule test |

## Roles

| Role | What it does |
|---|---|
| `general` | Base tools, shell dotfiles, NetworkManager addressing, routes and VLANs, link watchdog, sysctls |
| `oh_my_zsh` | Oh My Zsh with powerlevel10k and plugins at pinned commits |
| `unattended_upgrades` | Unattended upgrades for Debian, Raspbian and Raspberry Pi OS |
| `postfix` | Send-only relay to an authenticated SMTP server or a Mailrise gateway |
| `nas_client` | NFS/CIFS mounts with boot-safe automount options |
| `rpi5_cluster` | Pi 5 k3s node tuning: boot config, sysctls, journald, k3s memory protection, swap, NIC watchdog |
| `oled_display` | System status on an SSD1306 I2C display |
| `pwm_fan_control` | Temperature-driven PWM fan service |
| `restic_baremetal` | Scheduled restic backups of the host, with Apprise notifications |
| `longhorn_host` | Host packages and modules for Longhorn |
| `one_password` | 1Password CLI, optionally with a service account token for root |
| `nut_client` | NUT client with upssched notifications |
| `ufw` | ufw with a list of rules |
| `unbound` | Local validating resolver forwarding over TLS |
| `pihole_host` | Pi-hole host extras: ICMPv6 redirects, a certificate fed from Kubernetes, dnsmasq lines, swap size and earlyoom |
| `promtail` | Promtail log shipper at a pinned release |
| `printer_maintenance` | Scheduled nozzle-check and purge prints for inkjets |
| `unifi_unvr` | UniFi NVR as a NAS: Protect off, share accounts, RAID scrub, routes, DNS |
| `nfs` | NFS server, kernel or nfs-ganesha |
| `samba` | Samba with public, private and Time Machine shares |
| `rclone` | Pinned rclone with its web GUI and a nightly sync to Backblaze B2 |
| `smartctl_exporter` | Prometheus smartctl exporter from Debian's package |
| `udm_local_domain` | Keeps a local domain in a UniFi gateway's dnsmasq config |

`prometheus.prometheus.node_exporter` comes from the collection.

## Usage

Requirements: [uv](https://docs.astral.sh/uv/), the 1Password CLI, SSH access
to the hosts. On macOS also GNU tar (`brew install gnu-tar`): the node_exporter
role unpacks its release archive on the controller.

Secrets are resolved once per run by `op run` from the references in
[`op.env`](op.env); the inventory reads them from the environment, and a run
started without `op run` stops at the first secret it needs.

```bash
uv sync
uv run ansible-galaxy collection install -r requirements.yml
op run --env-file=op.env -- uv run ansible-playbook site.yml --check --diff
op run --env-file=op.env -- uv run ansible-playbook site.yml
```

Limit a run with `--limit <host>` or `--tags <role>`; every role is tagged with
its own name.

The Pi-hole host reads its web certificate from the cluster with a token that
can only `get` that one secret. The ServiceAccount, Role and token Secret live
with cert-manager in the GitOps repository; the token is copied once into the
1Password item `op.env` points to.

The Pi-hole install itself is vanilla. Its config is copied from the primary
Pi-hole in the cluster by nebula-sync, except `misc.dnsmasq_lines`: the Pi-hole
API refuses changes to it, so `pihole_host` sets it from
`pihole_host_dnsmasq_lines` (the DNSSEC negative trust anchors in
`inventory/host_vars/rPi.yml`). Keep that list identical to
`FTLCONF_misc_dnsmasq_lines` in the GitOps repository: if they differ, every
nebula-sync config sync to this host fails.

## Tests

CI runs gitleaks, yamllint, ansible-lint (production profile), a syntax check
and one Molecule scenario per role. A scenario converges the role in a Debian 13
container, converges it again and fails on any change, then verifies the result.
Hardware-bound parts (NetworkManager, I2C, GPIO, kernel modules) are switched off
in the scenarios and checked with `--check --diff` against the real hosts.

Locally, with Podman instead of Docker:

```bash
export DOCKER_HOST="unix://$(podman machine inspect --format '{{.ConnectionInfo.PodmanSocket.Path}}')"
cd roles/<role> && uv run molecule test
```

## Versions

Tools are pinned in `pyproject.toml`/`uv.lock`, collections in
`requirements.yml`, and downloaded software and git checkouts in role defaults
or inventory vars next to a `# renovate:` comment. Renovate keeps all of them
current.
