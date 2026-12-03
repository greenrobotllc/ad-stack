# GreenRobot ad stack

Runs the [GreenRobot Adserver](https://github.com/greenrobotllc/adserver) (mediation) and the
[Liberty Ad Network](https://github.com/greenrobotllc/adnetwork) together on one Linux server:

```
 game (LibertyAds SDK) ──► ads.example.com ── adserver ──(private network)──► adnetwork
                           network.example.com ─────────────────────────────► adnetwork
                                   ▲
                 Caddy: automatic HTTPS, HTTP/3, gzip/zstd
           MySQL 8.4 (one database + user per app) · Redis · queue workers · schedulers
```

The adserver reaches the network over the stack's private network (`ADNETWORK_INTERNAL_URL`), so
mediation adds no public round trip; the network still hands out its public URLs.

## Local development

```bash
./scripts/dev.sh          # fresh demo data each run;  --keep to keep it
```

Starts the network on http://127.0.0.1:8001 and the adserver on http://127.0.0.1:8002 with SQLite, seeds demo
accounts (password `password`), connects the adserver to the network with a generated API key and creates a
rewarded zone (network first, house ad second). Needs PHP 8.3+, Composer, Node and the two app checkouts next to
this folder. Nothing here is for production: the demo seeders refuse to run unless `APP_ENV=local`.

## Size

One small VPS is plenty to start. Rough numbers for a 30-second 720p creative (~5 MB):

| Plan | Fits | Transfer |
| --- | --- | --- |
| 8 GB RAM, 2 vCPU, 160 GB SSD, 4 TB/month | both apps, ~800k video views/month | 4 TB |
| 16 GB RAM, 4 vCPU, 320 GB SSD, 8 TB/month | headroom, ~1.6M views/month | 8 TB |

Bandwidth for video is the real limit. Past that, put creatives on a CDN or object storage with
free egress (set the network's `FILESYSTEM_DISK=s3` with an S3-compatible bucket) and the server
only handles small JSON requests.

## First deploy

1. **Server**: a fresh Ubuntu 24.04 VPS. As root, harden it and install Docker:
   ```bash
   bash scripts/provision-ubuntu.sh deploy "$(cat ~/.ssh/id_ed25519.pub)"
   ```
   (SSH keys only, firewall open for 22/80/443, fail2ban, automatic security updates, swap.)
2. **DNS**: A/AAAA records for both hostnames → the server.
3. **Code**, as the `deploy` user:
   ```bash
   git clone https://github.com/greenrobotllc/adserver
   git clone https://github.com/greenrobotllc/adnetwork
   git clone https://github.com/greenrobotllc/ad-stack
   cd ad-stack && cp .env.example .env && nano .env      # domains, e-mail, generated passwords
   cp ../adserver/.env.example ../adserver/.env
   cp ../adnetwork/.env.example ../adnetwork/.env       # Stripe keys, mail, etc.
   ```
   Database host, names, users, passwords and `APP_URL` are injected by `compose.yml`; you do not
   need to repeat them in the app `.env` files. Give each app its own key:
   ```bash
   docker compose build
   docker compose run --rm --no-deps adserver php artisan key:generate --show    # → APP_KEY in ../adserver/.env
   docker compose run --rm --no-deps adnetwork php artisan key:generate --show   # → APP_KEY in ../adnetwork/.env
   ```
4. **Start**: `./scripts/deploy.sh` (builds, migrates, caches, starts everything).
5. **Admins**:
   ```bash
   docker compose exec adserver php artisan adserver:make-admin you@example.com
   docker compose exec adnetwork php artisan adnetwork:make-admin you@example.com   # after registering on the network
   ```
6. **Connect them**: on the network, add your game as a site, create a *Rewarded* widget and an API key
   (Account page). On the adserver: *Liberty Network* → URL + key → *Test connection*, then create a
   rewarded zone and add the unit as a source. The zone key (`rz_…`) goes into your game.
7. **Stripe** (network deposits): add a webhook endpoint `https://network.example.com/stripe/webhook`
   for `checkout.session.completed` and `checkout.session.async_payment_succeeded`, and put its signing secret in `STRIPE_WEBHOOK_SECRET`.
8. **Backups**: `crontab -e` →
   `15 3 * * * /home/deploy/ad-stack/scripts/backup.sh >> /home/deploy/backup.log 2>&1`
   and set `BACKUP_REMOTE` to an rclone remote for off-site copies. Test a restore once.

## Updates

```bash
./scripts/deploy.sh --pull
```

## Operations

- Logs: `docker compose logs -f adnetwork` (apps log JSON to stdout; Docker rotates them).
- Shell: `docker compose exec adnetwork php artisan tinker`.
- Uploaded creatives live in the `adnetwork_storage` volume and are included in backups.

## License

MIT (the apps it deploys are GPL-3.0).
