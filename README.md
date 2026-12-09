# Homebox Inventory for TerraMaster TOS 7

An independent community package that installs [Homebox](https://github.com/sysadminsmedia/homebox)
— a self-hosted home inventory — as a Docker application in the TerraMaster
TOS 7 App Center.

The package uses the official upstream image
`sysadminsmedia/homebox:0.27.1` from Docker Hub, pinned by tag **and** digest,
unmodified. The container runs as the non-root user `1000:1000` and keeps its
SQLite database and attachments in the application data directory.

- **App Center name:** Homebox Inventory (distinct from other Homebox listings)
- **App ID:** `homeboxdocker`
- **Version:** `0.27.1-3`
- **Web UI:** `http://<NAS-IP>:8144/` (container port `7745/tcp`)
- **Data:** `/Volume1/DockerAppData/homeboxdocker/data/`
- **Help and privacy:** <https://moechz.github.io/homebox/>

## What the application does

Homebox catalogues the things in your home: items, locations, tags and custom
fields, with serial and model numbers, purchase and sold information,
warranties, maintenance records, notes, photos and documents. It can print QR
labels, import and export CSV, create full ZIP backups and produce reporting
and purchase-price statistics. It supports multiple users and collections,
roles, invitations, API keys, optional OIDC single sign-on, optional
notifications and optional Meilisearch search.

The package does not add or modify application code. It adds only the TOS
metadata, the compose file, a small non-root entrypoint wrapper and the
documentation in this repository.

## Repository layout

| Path | Purpose |
|---|---|
| `src/config.ini` | TOS application metadata: id, display name, help URL, icon, path, port, version/platform placeholders. |
| `src/homeboxdocker.lang` | 23-language store text (14 required by TOS). |
| `src/homeboxdocker.svg` | Transparent-background application icon. |
| `src/docker-compose.yml` | Single-service compose file with the embedded entrypoint and `x-app-meta`. |
| `src/entrypoint.sh` | Generates the API-key pepper once in `/data` and starts the upstream binary as uid 1000. |
| `scripts/build.sh` | Stages the four package files, renders placeholders, embeds the entrypoint, runs `tools/verify.py` and packs the archive. |
| `scripts/build-dual.sh` | Builds the `x86_64` and `aarch64` archives, writes both `.sha256` files and runs the official self-test. |
| `tools/verify.py` | Review-standards self-check used by the build. |
| `test/smoke.sh` | Functional smoke test: home page, status API, registration, login, statistics API. |
| `test/install-and-verify.sh` | On-device install/restart/data checks (requires root). |
| `docs/index.md` | Rendered help page and full privacy policy (GitHub Pages). |
| `PRIVACY.md` | Privacy policy. |
| `NOTICE.md` | Upstream license, image digest, trademark and packaging notices. |
| `LICENSE` | MIT license for the packaging files. |
| `LICENSE-AGPL-3.0` | Complete upstream AGPL-3.0 license text. |
| `CHANGELOG.md` | Per-version remediation history. |

## Install and first login

1. Open **App Center**, search for **Homebox Inventory**, choose **Install**.
   DockerEngine is installed automatically if it is missing.
2. Open `http://<NAS-IP>:8144/` or click **Open**.
3. Register the first account. It becomes the owner of the default collection.
4. Optionally invite users from **Collection → Members**, create API keys from
   **Profile → API keys**, or import an existing export from
   **Collection → Tools → Import**.

The application needs no external database or cache. The default search driver
is SQLite. Meilisearch, OIDC, SMTP, notification URLs, cloud storage and
OpenTelemetry are optional and off until configured.

## Data and uninstall

| | |
|---|---|
| Data root | `/Volume1/DockerAppData/homeboxdocker/data/` |
| Database | `homebox.db` plus `-wal` and `-shm` |
| Attachments | `<data>/<group-uuid>/documents/<hash>` |
| API-key pepper | `<data>/api_key_pepper` (mode `0600`) |
| Logs | Docker's log store for `homeboxdocker` |

The entrypoint uses `umask 077`, so new database, attachment and export files
are private to uid 1000.

- **Backup:** stop the container and copy the data folder, or use
  **Collection → Tools → Backups** to create and download a ZIP.
- **Update:** install the new version from App Center. The data folder is
  reused. Back up first.
- **Uninstall:** uninstalling keeps the data folder by default. Select
  **delete data** to remove it, or delete
  `/Volume1/DockerAppData/homeboxdocker/` in **File Manager**. Docker packages
  have no uninstall hook, so the folder is the authoritative deletion channel.

There is no automatic expiry of inventory data. Deleting an item, attachment,
account or the data folder is the deletion mechanism.

## Privacy

The complete policy is in [PRIVACY.md](PRIVACY.md) and in the rendered help page
<https://moechz.github.io/homebox/> (the target of the `help` link in
`config.ini`).

Short version:

- Everything you enter stays in the SQLite database and attachment folder on
  your NAS. The packager receives nothing and operates no server.
- The package disables Homebox's hourly GitHub release check and its optional
  analytics, so it makes **no outbound request** after the initial Docker Hub
  image pull.
- Optional features — OIDC, SMTP, notifier URLs, barcode lookup, Meilisearch,
  S3/GCS/Azure storage, OpenTelemetry — contact only the destinations you
  configure. The full endpoint table, data sent, destination and retention
  periods are in the policy.
- Passwords are hashed with Argon2id. Session cookies are `HttpOnly` and
  `SameSite=Lax`; they become `Secure` over HTTPS.
- You can access, correct and delete your data through the UI, the API, the
  export/backup tools, **Profile → Delete account**, or by deleting the data
  folder.

## Security and TLS

The App Center entry opens the UI over plain **HTTP** on port 8144. On a trusted
LAN this is ordinary LAN exposure, but passwords and inventory data are not
encrypted in transit. Do not expose port 8144 directly to the internet.

Terminate TLS at a reverse proxy or use a VPN. A minimal Caddy example:

```caddyfile
homebox.example.com {
    reverse_proxy 127.0.0.1:8144
}
```

Set `HBOX_OPTIONS_HOSTNAME=https://homebox.example.com` in the application
environment and ensure the proxy forwards `X-Forwarded-Proto: https`. For nginx,
forward `Host`, `X-Forwarded-Proto` and `X-Forwarded-For` in the same way.

The container has `cap_drop: [ALL]`, `no-new-privileges:true`, no privileged
mode, no host network and no Docker socket. The image is pinned by digest.

## Build and verification

```bash
bash scripts/build-dual.sh 0.27.1-3
python3 stage.py work/homebox --timeout 300
python3 smoke.py work/homebox --timeout 300
```

`scripts/build.sh` runs `tools/verify.py`, which enforces the archive layout,
JSON validity, required fields, language coverage, version consistency,
Docker-Hub-only image, fixed digest, non-root user, healthcheck/TZ/restart on
every service, data paths below the application data root, no `/Volume*`
wildcard, the rendered-Pages `help` policy, no source-browsing `help` URL, and
the icon limits.

The official `TOSAppSelfTestingTool -c` check is run on both archives by
`build-dual.sh`. `stage.py` starts the package in an isolated project with a
temporary host port and a staging data directory. `smoke.py` additionally
checks restart stability, fatal log lines and the functional flow in
`test/smoke.sh`.

## Notices and licenses

Homebox is Copyright its upstream contributors and is licensed under
**AGPL-3.0**. The complete license text is in
[LICENSE-AGPL-3.0](LICENSE-AGPL-3.0). The container image is pulled from Docker
Hub and is not redistributed by this repository. The image is
`sysadminsmedia/homebox:0.27.1` pinned at digest
`sha256:9d0b64776c694f018c0ca06faf52105a33ca376024f46bb58e6ab0e2b728bb61`.

The packaging files in this repository are licensed **MIT** (see
[LICENSE](LICENSE)). Homebox and TerraMaster names and logos belong to their
owners. This is an independent community package, not affiliated with the
Homebox authors or TerraMaster. See [NOTICE.md](NOTICE.md) for the full
attribution and third-party component notes.

## Troubleshooting

| Symptom | What to do |
|---|---|
| Page does not open | `docker ps -a \| grep homebox`, `ss -tln \| grep 8144`, `docker logs homeboxdocker`. |
| Container restarts | `docker logs homeboxdocker` — the first lines name the failing path. Check data-folder ownership (uid 1000). |
| "unable to open database file" | The data directory is not writable by uid 1000. |
| Forgot owner password | Configure SMTP before relying on password reset by e-mail, or restore a backup. |
| Barcode lookup fails | The public Open Facts/UPCitemdb services may rate-limit. Lookups are optional. |
| Data gone after update | Make sure the data folder was kept. It lives at `/Volume1/DockerAppData/homeboxdocker/data/`. |
| Port 8144 in use | Another application uses the port. The platform does not reserve ports; the two cannot run together. |

## Support

Open an issue at <https://github.com/Moechz/homebox/issues> with the NAS model,
TOS version, architecture and `docker logs homeboxdocker`. Do not include
inventory data, attachments, passwords or API keys.

---

Packaged for TOS 7 by Moechz. Homebox is developed by the Homebox contributors
under AGPL-3.0. This is an independent community package.
