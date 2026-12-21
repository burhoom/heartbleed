# Game design — Heartbleed Attack (CVE-2014-0160)

Adapted from the SEED *Heartbleed Attack Lab* (© Wenliang Du, CC BY-NC-SA 4.0) to the
CyberRangeCZ platform, following the same conventions as the proven
`mitnick-attack-scenario` repo.

## Narrative

The student is handed a workstation (`attacker`) and a target (`server`) that runs a TLS
service built on a vulnerable OpenSSL (1.0.1f). A background "activity daemon" plays the role
of a busy site administrator: it repeatedly logs in and sends a private message over TLS, so
the server's heap is always full of fresh secrets. The student uses the well-known `attack.py`
Heartbleed tool to read those secrets straight out of memory, learns how the payload-length
field controls the leak, and finally patches the server and proves the leak is closed.

## Levels (training worth 20 points)

| Order | Type | Title | max_score | Flag | How it's obtained |
|-------|------|-------|-----------|------|-------------------|
| 0 | INFO | Introduction | — | — | read-only |
| 1 | ACCESS | Get Access | — | passkey `start` | log in, confirm `attack.py` is present |
| 2 | TRAINING | Task 1: Launch the attack | 7 | `flag_task1` (variant) | leak the admin session secret `FLAG1-…` from memory |
| 3 | TRAINING | Task 2: Play with the payload length | 7 | `flag_task2` (variant) | leak the longer private-message secret `FLAG2-…`; explore the benign boundary |
| 4 | TRAINING | Task 3: Countermeasure & bug fix | 6 | `flag_task3` (variant) | bring up the patched (1.0.1g) build; it releases `FLAG3-…` to a student-readable file |

This maps 1:1 onto the three SEED tasks (launch / understand the length field / fix), with an
INFO briefing and an ACCESS gate added as the platform expects. Hint penalties run from
**-0.5** to **-2**, matching the course's grading convention.

## How each flag lives in the sandbox

- **`flag_task1` / `flag_task2`** are *not* planted in files at rest — they are pushed through
  the vulnerable server's memory by `server-code/activity.sh`. Each is tagged with a short,
  greppable prefix (`FLAG1-` / `FLAG2-`) so students can locate it in the ~16 KB memory dump;
  the **value the student submits is the raw 16-char APG password**, i.e. everything after the
  prefix. `flag_task2` is embedded in a longer HTTP body so that a very small `-l` is less
  likely to reach it, which gives the length discussion something concrete to show.
- **`flag_task3`** gates on the patch action. The patched service (`heartbleed-server-fixed`,
  OpenSSL 1.0.1g) writes `FLAG3-<value>` into a bind-mounted `task3-result/` directory only
  when it starts. If the student never brings up the patched build, the file never appears.
  Both services publish host port 9443, so only one runs at a time — stopping the vulnerable
  one and starting the fixed one is the whole Task 3 workflow.

Flags are supplied to provisioning by the APG and passed to `docker compose` through the
**environment of the Ansible task only** — there is deliberately no `.env` file written to
disk next to the compose file.

## Why OpenSSL `s_server` is enough

`attack.py` speaks the raw TLS record layer: ClientHello → wait for the server's hello flight
→ send a malformed HeartbeatRequest. The heartbeat handler lives in `libssl`, below the
application, so any program linked against vulnerable OpenSSL 1.0.1f — including the stock
`openssl s_server` — is exploitable. That keeps the victim image small: no Apache/ELGG stack
is needed, just `s_server -www` plus the activity daemon feeding it secrets.

## Past errors this rebuild deliberately avoids

These are the concrete sandbox-creation failures seen before (here and/or in the Mitnick
scenario), and how this repo prevents each:

1. **`requirements.yml` format.** The platform wants a *bare top-level list* of roles with
   *pinned* versions (`version: v1.0.0`, not `master`), exactly like the working Mitnick repo —
   not a `roles:`-wrapped list with `version: master`. Role names are referenced bare in the
   playbook (`user-access`, `chrony`, `sandbox-logging`), not as `cyberrangecz.<name>`.
2. **`sandbox-logging` misconfiguration.** The role needs the full `slf_*` variable block and a
   `central_syslog_ip`; calling it bare (as an earlier draft did) misconfigures central logging.
   The playbook copies the known-good block verbatim.
3. **`user-access` username.** The role's default username is *not* the one the lab assumes.
   We override it to `trainee` (+ `Password123`, sudo) on both hosts, so `/home/trainee` exists
   before any `copy`/`chown` into it — otherwise provisioning dies with
   "failed to look up user …". Username matches the Mitnick scenario.
4. **Ansible interpreter.** The SEED image has no `/usr/bin/python` (python2), which breaks
   "Gathering Facts". We do not pin `ansible_python_interpreter` to python2; Ansible discovers
   python3 on its own. (`python2` is still installed *for the student* — see next point.)
5. **`attack.py` needs Python 2 at runtime.** The script's shebang is `#!/usr/bin/python` and it
   uses python2 syntax, but the SEED 20.04 image ships python3 only. The attacker role installs
   `python2` and points `/usr/bin/python` at it, so the lab sheet's `./attack.py …` runs verbatim.
6. **Docker build depending on openssl.org.** Earlier the Dockerfile `wget`ed the OpenSSL source
   at build time; if that host is slow/unreachable the whole sandbox build fails. The source
   tarballs for 1.0.1f and 1.0.1g are now **vendored in-repo** and `COPY`ed into the build (wget
   remains only as a fallback). The sole remaining network dependency is pulling `gcc:4.9` from
   Docker Hub.
7. **Task 3 building at runtime.** Both images are built at provisioning time
   (`docker compose --profile fixed build`), so the student's Task 3 is an instant `up -d`
   with no build and no internet — not a multi-minute surprise inside the sandbox.
8. **Compose "success" with a dead container.** `up -d` can report success even if the container
   then exits; the server role explicitly `docker inspect`s `.State.Running` and fails the build
   (dumping `docker logs`) if the victim is not actually up.

## Honesty / integrity note

The student login has sudo (`trainee` / `Password123`). A determined student could therefore
`sudo docker inspect`/`exec` the victim container to shortcut Tasks 1–2. This platform's
training threat model tolerates that — the learning objective and the required written report
(see §4 of the SEED PDF) are what matter. To harden into a strict CTF, drop sudo from the
server's `user-access` and inject the Task 1/2 secrets via a root-600 file the daemon sources
(stripping them from the container environment).

## MITRE ATT&CK mapping (left out of training.json to match the known-good schema)

- Tasks 1 & 2 → **T1212 Exploitation for Credential Access** (the leak enables T1552/T1555-style
  credential theft).
- Task 3 is a remediation task — no offensive technique.

## Testing checklist

1. **Docker mechanics (local, no cloud needed):**
   - `cd provisioning/roles/server/files/Labsetup`
   - `FLAG_TASK1=TESTFLAGONE00001 FLAG_TASK2=TESTFLAGTWO000002 docker compose up -d --build heartbleed-server`
   - From a Python 2 box: `./attack.py <server-ip> -p 9443 -n 30 -a loot.txt && grep -a FLAG loot.txt`
   - Expect `FLAG1-TESTFLAGONE00001` and `FLAG2-TESTFLAGTWO000002`.
   - Patched path: `FLAG_TASK3=TESTFLAGTHREE0003 docker compose --profile fixed up -d heartbleed-server-fixed`,
     re-run the attack (now benign), then `cat task3-result/flag_task3.txt`.
2. **The real test is the cloud redeploy** — Ansible + APG only run there.
