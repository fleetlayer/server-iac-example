# 09. The agents VM: one Unix user per role

Builds, on the `agents` VM (`ansible/roles/agents_vm`):

- **Your login user** (`owner.unix_user`), without sudo: software arrives
  through this role, never by hand.
- **A Unix user per agent role**, from `agents_vm_agents` in
  `ansible/roles/agents_vm/defaults/main.yml`. The example has two:

  | User     | Role                                       | Gets                                                                                        |
  | -------- | ------------------------------------------ | ------------------------------------------------------------------------------------------- |
  | `triage` | reads email and other text strangers wrote | Claude Code and its instructions; **no** secrets, so a hostile message has nothing to steal |
  | `worker` | a general background worker                | Claude Code, its instructions, the `agents` vault's service account                         |

- For every user: a private home (0700), lingering (its services run with nobody
  logged in), Claude Code, and a **herdr** server as a user service, so its tabs
  keep running with no laptop attached.
- Tailscale SSH (`tag:agents`), so you reach each user from your laptop with no
  keys on the VM and no open port.
- Monitoring: node exporter, plus a report of each user's must-run services
  (herdr, and the Fleetlayer node after guide 10), with alerts when one stops.

## Why a user per role

Every process of a Unix user can read every file that user owns and act as any
of its sessions: its tokens, its transcripts, its sign-ins. Two agents in one
user trust each other completely, whatever their instructions say. The Unix user
is the boundary the machine actually enforces, so it's the unit everything else
attaches to: secrets (which vault token a user gets), network rules, and
Fleetlayer's access policy (one node per user). Sessions inside a role come and
go freely; nothing is configured per session.

The usual roles: your own everyday work; an agent that reads untrusted input; a
worker; an infrastructure agent that changes this repository (give it its own
user, and a 1Password service account with access to only what it applies, when
you're ready to let an agent apply changes unattended).

## 1. Choose the roles

Edit `agents_vm_agents` (name, purpose, working directory, `op_token`, and any
services of its own that must always run). Each name must also be in the `ssh`
rule of `terraform/tailscale/acl.json` (apply `tailscale` after changing it).

## 2. Apply

```bash
./scripts/ansible/agents.sh
```

## 3. Sign in Claude Code, once per user

**Person:** for each user, start Claude Code in a terminal on the VM and sign in
(`claude auth login`, open the link, paste the code back). Never copy one user's
or machine's sign-in folder to another: two machines refreshing the same sign-in
knock each other out. With several users and several Claude accounts,
Fleetlayer's guide on many accounts sets up long-lived setup tokens instead:
<https://fleetlayer.ai/docs/guides/claude-accounts/>.

## 4. See the tabs from your laptop

```bash
herdr machine add <you>@agents --label agents
herdr machine add triage@agents --label triage
herdr machine add worker@agents --label worker
```

Your laptop's herdr now shows each user's tabs next to its own. Install the same
herdr version on the laptop as `agents_vm_herdr_version`.

Start each session in a project or scratch folder (the user's `workdir`), never
the home folder: Claude Code asks whether to trust a folder and never remembers
the answer for the home folder, so an unattended session there waits forever.

## Check

```bash
ssh <you>@agents 'id; ls -ld ~; systemctl --user is-active herdr; claude --version'
ssh triage@agents 'ls ~/.config/op/ 2>/dev/null | wc -l'      # 0: triage holds no token
ssh triage@agents 'cat /home/<you>/.bashrc' 2>&1 | grep -c "Permission denied"   # 1
ssh debian@<hosts.agents> "curl -s localhost:9100/metrics" | grep agents_vm_user_unit_active   # 1 for herdr, per user
```

Next: [10. Fleetlayer](10-fleetlayer.md).
