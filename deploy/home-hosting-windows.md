# Self-hosting on your PC (Windows) — free, with your own domain

Run the whole site on your own computer and put it online at your own domain,
over HTTPS, for the price of a domain name (~$10–12/year) and a little
electricity. No cloud bill, no port forwarding, and your home IP stays hidden.

**How it works:** Docker runs the app on your PC. A free **Cloudflare Tunnel**
makes an *outbound* connection to Cloudflare, which serves your domain with
HTTPS and forwards visitors back down the tunnel to the app. Because the
connection is outbound, you never open a port on your router.

### Good to know first
- **The site is only up while your PC is on and awake.** Leave it running, or
  accept it's reachable only when your machine is. (Tip: set Windows to never
  sleep, or at least "sleep: never" while plugged in.)
- **Video playback speed is limited by your home upload bandwidth** (often
  10–35 Mbps up). Fine for you and a handful of people; it won't serve a crowd.
- **You own backups.** Your videos and database are in the `data` folder next
  to the project — copy it somewhere safe now and then.

---

## 1. Install the tools

1. **Docker Desktop** — https://www.docker.com/products/docker-desktop/
   Install it, launch it, and let it finish starting (whale icon in the system
   tray goes steady). Accept the WSL 2 prompt if asked.
2. **Git** (to get the code) — https://git-scm.com/download/win , or just
   download the repo as a ZIP from GitHub and unzip it.

Open **PowerShell**, then get the code and enter the folder:

```powershell
git clone https://github.com/dgc20/VideoHostingSite.git
cd VideoHostingSite
```

## 2. Get a domain onto Cloudflare (free)

1. Buy a domain anywhere (Cloudflare Registrar and Porkbun are near cost,
   ~$10/yr for a `.com`; `.xyz`/`.site` are often ~$1–3/yr).
2. Create a free account at https://dash.cloudflare.com , click **Add a site**,
   enter your domain, pick the **Free** plan.
3. Cloudflare gives you two **nameservers**. Set them at your registrar (where
   you bought the domain), replacing the existing ones. (Propagation can take
   a few minutes to a few hours.)

## 3. Create the tunnel and get its token

1. In the Cloudflare dashboard open **Zero Trust** (left sidebar) → **Networks**
   → **Tunnels** → **Create a tunnel** → choose **Cloudflared** → name it
   (e.g. `bjjvid`) → **Save**.
2. On the "Install connector" screen, **don't** install anything — just find
   the token. It's the long string right after `--token` in the command shown
   (starts with `eyJ...`). Copy it.
3. Click **Next**, then add a **Public Hostname**:
   - **Subdomain**: leave blank (or `www`), **Domain**: your domain.
   - **Type**: `HTTP`  ·  **URL**: `web:8000`
   - Save. (We route to `web:8000` because the app runs as the `web` service
     next to the tunnel.)

> Want both `example.com` and `www.example.com`? Add a second public hostname
> the same way, or just add the bare domain — Cloudflare handles the rest.

## 4. Configure and start

Create your settings file from the example:

```powershell
Copy-Item .env.example .env
notepad .env
```

Fill in:
- `SECRET_KEY` — generate one by running
  `docker run --rm python:3.12-slim python -c "import secrets;print(secrets.token_hex(32))"`
  and pasting the output.
- `TUNNEL_TOKEN` — the `eyJ...` token from step 3.
- `ADMIN_USERNAMES` — optional; your username, to see the jobs dashboard.

Then build and launch:

```powershell
docker compose up -d --build
```

The first build takes a few minutes (it downloads Python + ffmpeg). After it
finishes, open **https://yourdomain.com** — you should see the site, with a
valid HTTPS padlock. Create your account, set your belt, and start uploading.

## 5. Everyday commands

```powershell
docker compose logs -f          # watch what it's doing
docker compose ps               # see if it's running / healthy
docker compose down             # stop it
docker compose up -d            # start it again
docker compose up -d --build    # after pulling new code (git pull)
```

## Keep it running after a reboot
Docker Desktop has **Settings → General → "Start Docker Desktop when you sign
in"**. With the containers set to `restart: unless-stopped` (already
configured), they come back automatically after a reboot once Docker is up.

## Back up your data
Everything is in the `data` folder beside the project (`data\uploads`,
`data\videos.db`). Copy that folder to an external drive or cloud sync now and
then — that's your entire site's content and accounts.

## Troubleshooting
- **Site shows Cloudflare error 1033 / "tunnel not found"** — the `cloudflared`
  container can't reach Cloudflare or the token is wrong. `docker compose logs
  cloudflared` and re-check `TUNNEL_TOKEN` in `.env`.
- **502 / "web" errors** — the app container isn't healthy yet; `docker compose
  logs web`. Give it ~20s after start.
- **Padlock warning / redirect loops** — in Cloudflare, **SSL/TLS → Overview**,
  set encryption mode to **Full**, and turn on **Edge Certificates → Always Use
  HTTPS**.
- **Uploads fail at large sizes** — the app resumes automatically; re-select
  the same file to continue. The cap is 20 GB (`MAX_RESUMABLE_UPLOAD_GB`).

## Upgrading later to always-on hosting
If you outgrow "only up when my PC is on," the same image runs on any host that
takes a container — a cheap VPS, or Azure Container Apps (scale-to-zero, free
custom domain). Nothing about the app changes; only where the container runs.
