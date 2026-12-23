# CyberRangeCZ training — Heartbleed Attack (CVE-2014-0160)

A hands-on Heartbleed lab for the **CyberRangeCZ Platform**, adapted from the SEED *Heartbleed
Attack Lab* by Wenliang Du. Students leak secrets out of a vulnerable server's memory with
`attack.py`, learn how the heartbeat payload-length field drives the leak, then patch the
server and verify the fix.

This scenario follows the same proven structure as the companion
[`mitnick-attack-scenario`](https://github.com/burhoom/mitnick-attack-scenario) repo
(topology / variables / training.json / Ansible provisioning).

## Topology

```
                internet-connection (WAN, 100.100.100.0/24)
                                |
                           [ router ]  10.1.26.1
                                |
                 heartbleed-lan (10.1.26.0/24, user-accessible)
                    |                              |
            [ attacker ] 10.1.26.23         [ server ] 10.1.26.9
            SEED Ubuntu                    SEED Ubuntu
            attack.py (Python 2)           Docker: OpenSSL 1.0.1f TLS svc :9443
                                           (www.heartbleedlabelgg.com)
```

| Host | Image | Flavor | IP | Role |
|------|-------|--------|------|------|
| attacker | seed | m1.medium | 10.1.26.23 | Student workstation; ships `attack.py` |
| server | seed | m1.medium | 10.1.26.9 | Victim; vulnerable TLS service on TCP 9443 |
| router | debian-12-x86_64 | m1.small | 10.1.26.1 | Gateway to the WAN (needed for the Docker base-image pull) |

Student login on both boxes: **`trainee` / `Password123`** (sudo), created by the
`user-access` community role — matching the Mitnick scenario.

## Repository layout

```
topology.yml                 VMs, network, IPs
variables.yml                APG per-sandbox variant flags (flag_task1/2/3)
training.json                Levels, instructions, hints, scoring (worth 20 points)
game_design.md               Narrative + per-task design notes + gotchas
README.md                    This file
LICENSE / ATTRIBUTION.txt    Licensing & credit
provisioning/
  requirements.yml           Community roles (chrony, hosts-aliases, user-access, sandbox-logging)
  playbook.yml               hosts -> roles
  roles/
    hosts/                   common baseline on both lab hosts
    attacker/
      tasks/main.yml         installs Python 2, ships attack.py, maps the hostname
      vars/main.yml          /etc/hosts aliases
      files/attack-code/     attack.py (eelsivart / SEED), README.md
    server/
      tasks/main.yml         installs Docker, BUILDS both images, runs the vulnerable one, verifies it
      handlers/main.yml
      vars/main.yml          /etc/hosts aliases
      files/Labsetup/        Dockerfile, docker-compose.yml, vendored openssl-1.0.1{f,g}.tar.gz,
                             server-code/ (entrypoint, activity daemon)
```

## Deployment (platform UI)

1. Import this repo as a **sandbox definition**.
2. Build a **pool** — tick **"Generate variant sandboxes"** so each student gets unique flags.
3. Import `training.json` as a **training definition**.
4. Create a **training instance** against the pool.

## The three tasks

1. **Launch the attack** — leak the admin's session secret (`FLAG1-…`) from server memory.
2. **Play with the length** — leak a longer private-message secret (`FLAG2-…`) and find the
   benign boundary by shrinking `-l`.
3. **Countermeasure & fix** — bring up the patched (1.0.1g) build, confirm the attack fails,
   collect `FLAG3-…`, and explain the missing bounds check in the lab report.

In every task the submitted flag is the **16-character value after the `FLAGn-` prefix**.

## Flags at a glance

| Flag | APG type | Delivered by |
|------|----------|--------------|
| `flag_task1` | password(16) | activity daemon → server heap → Heartbleed leak |
| `flag_task2` | password(16) | activity daemon (longer blob) → server heap → leak |
| `flag_task3` | password(16) | patched container writes it to `task3-result/` on start |

## Why the Docker victim (and why it is self-contained)

The SEED Ubuntu 20.04 image ships a patched OpenSSL, so Heartbleed cannot be reproduced
natively on it. The victim therefore builds the vulnerable library (OpenSSL **1.0.1f**) and a
patched one (**1.0.1g**) inside `gcc:4.9` containers. The OpenSSL **source tarballs are
vendored in this repo** and `COPY`ed into the build, so the build does **not** depend on
openssl.org being reachable — only the `gcc:4.9` base image is pulled from Docker Hub (hence
the router + WAN). Both images are built at provisioning time, so Task 3 is an instant `up`.

## Local testing of the container mechanics (no platform needed)

```
cd provisioning/roles/server/files/Labsetup
FLAG_TASK1=TESTFLAGONE00001 FLAG_TASK2=TESTFLAGTWO000002 \
  docker compose up -d --build heartbleed-server
# from a Python 2 host on the same network:
./attack.py <server-ip> -p 9443 -n 30 -a loot.txt && grep -a FLAG loot.txt
# patched path:
FLAG_TASK3=TESTFLAGTHREE0003 docker compose --profile fixed up -d heartbleed-server-fixed
cat task3-result/flag_task3.txt
```

The real test of provisioning + APG is a **cloud redeploy** on the platform.

## Credit & license

Lab concept and task text adapted from the SEED project's *Heartbleed Attack Lab* by Wenliang Du
(https://seedsecuritylabs.org/), licensed CC BY-NC-SA 4.0. `attack.py` originates from a public
gist (eelsivart), modified for SEED; the author disclaims copyright on it. See `ATTRIBUTION.txt`.
For training use in an isolated sandbox only — never point `attack.py` at a system you do not own.
