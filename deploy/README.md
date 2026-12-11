# Hosting the dashboard

The dashboard is an R Shiny app (`dashboard/app.R`). Shiny needs a running R
process on a server (it is not a static site), so there are two ways to put it online.

## Option 1: Posit Connect Cloud (free, taught in the w41 lab)
Push the repo to GitHub, sign in at connect.posit.cloud, choose "Publish → Shiny",
pick the repo and `dashboard/app.R`. No server to maintain. Good for the hand-in link.

## Option 2: Your own VPS (Docker + Caddy, HTTPS included)

**Server:** any Ubuntu 22.04/24.04 VPS with at least 1 GB RAM (2 GB is comfortable).
Each R process holds the 33 MB CSV in memory (~300-500 MB).

1. **Point a domain at the VPS** (optional but needed for HTTPS): add an `A` record,
   e.g. `strikes.example.com → <VPS IP>`.
2. **Install Docker** on the VPS:
   ```bash
   curl -fsSL https://get.docker.com | sh
   sudo usermod -aG docker $USER   # log out and in again
   ```
3. **Get the code** (the cleaned `dashboard/data/clean.csv` is in git):
   ```bash
   git clone <your-repo-url> dashboard-site && cd dashboard-site/deploy
   ```
4. **Set the domain** and start:
   ```bash
   echo "DOMAIN=strikes.example.com" > .env     # skip this line to use http://<VPS IP>
   docker compose up -d --build
   ```
   The first build takes a few minutes. Then open `https://strikes.example.com`.
5. **Firewall:** allow ports 80 and 443 (`sudo ufw allow 80,443/tcp`).

**Update after changing the app:** `git pull && docker compose up -d --build`
**Logs:** `docker compose logs -f dashboard`
**Stop:** `docker compose down`

### Run the same container on your own PC
With Docker Desktop: from the repo root,
`docker build -f deploy/Dockerfile -t wildlife-dashboard . && docker run -p 3838:3838 wildlife-dashboard`,
then open http://localhost:3838.
