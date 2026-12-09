---
title: Homebox Inventory for TerraMaster TOS
---

# Homebox Inventory for TerraMaster TOS 7

Homebox is a self-hosted home inventory: catalogue items, locations, tags and
custom fields, attach photos and documents, track warranties, maintenance and
purchase prices, print QR labels and import or export CSV and ZIP backups. It
supports multiple users and groups, API keys, optional OIDC single sign-on and
optional notifications.

This package installs Homebox as a Docker application in the TerraMaster App
Center. It uses the official upstream image `sysadminsmedia/homebox:0.27.1`
from Docker Hub, pinned by digest, unmodified. The container runs as uid 1000
and keeps its SQLite database and attachments under
`/Volume1/DockerAppData/homeboxdocker/`.

This page is the target of the **Help** link in the App Center and contains the
complete privacy policy at the bottom.

## Install

1. Open **App Center**, search for **Homebox Inventory** and choose **Install**.
   DockerEngine is installed automatically when it is missing.
2. The application creates `/Volume1/DockerAppData/homeboxdocker/data/` on
   first start.
3. Open `http://<NAS-IP>:8144/` or click **Open** in App Center. The App Center
   entry uses the same address.

## First login

The first visit shows the registration page. Register the first account with a
name, e-mail address and password. That account becomes the owner of the
default collection. You can then:

- add locations, items and tags,
- invite additional users from **Collection → Members**,
- create API keys from **Profile → API keys**,
- import an existing Homebox export from **Collection → Tools → Import**,
- change the data location or other settings in the application's environment.

If registration is disabled later, an existing owner can invite users or create
accounts through the API.

## Features

- **Inventory** — items and locations with quantity, serial and model numbers,
  manufacturer, purchase/sold information, warranty and maintenance dates,
  custom fields, notes and tags.
- **Attachments** — photos, documents and receipts, with thumbnails. The image
  can read HEIC/AVIF/JPEG XL metadata and generate thumbnails.
- **Labels** — QR code labels for items and locations.
- **Import/export** — CSV import/export and full collection backups as ZIP.
- **Reporting** — bill of materials and purchase-price statistics.
- **Multi-user** — collections, members, roles (owner/user/attachments) and
  invitations.
- **Search** — SQLite/database search by default. An optional Meilisearch
  server can be configured.
- **Automation** — API keys and a REST API documented at `/swagger/`.
- **Optional integrations** — OIDC single sign-on, SMTP e-mail, notification
  URLs, barcode lookups, S3/GCS/Azure storage and OpenTelemetry. All are off
  until you configure them.

## Configuration

The package sets these environment variables:

| Variable | Value | Meaning |
|---|---|---|
| `TZ` | `Asia/Shanghai` | Container time zone. Change it in the application settings if needed. |
| `HBOX_LOG_LEVEL` | `info` | Log verbosity. |
| `HBOX_OPTIONS_GITHUB_RELEASE_CHECK` | `false` | The upstream default is `true` (hourly GitHub release check). This package disables it so it makes no phone-home request. Set to `true` if you want update notifications. |
| `HBOX_OPTIONS_ALLOW_ANALYTICS` | `false` | Upstream analytics are opt-in. This package keeps them off. |

`HBOX_AUTH_API_KEY_PEPPER` is set by the entrypoint from
`/data/api_key_pepper`. The file is generated on first start and kept at mode
`0600`. Do not change or delete it unless you intend to invalidate all API keys.

Common optional variables (all default to off/unset):

| Variable | Meaning |
|---|---|
| `HBOX_OPTIONS_HOSTNAME` | Public base URL, used in password-reset links and behind a TLS reverse proxy. |
| `HBOX_OIDC_ISSUER_URL`, `HBOX_OIDC_CLIENT_ID`, `HBOX_OIDC_CLIENT_SECRET` | OIDC single sign-on. |
| `HBOX_MAILER_*` | SMTP server for password resets and invitations. |
| `HBOX_OPTIONS_ALLOW_ANALYTICS` | Upstream analytics (leave `false`). |
| `HBOX_OPTIONS_GITHUB_RELEASE_CHECK` | Upstream GitHub release check (leave `false` for no outbound traffic). |
| `HBOX_SEARCH_DRIVER` | `database` (default) or `meilisearch`. |
| `HBOX_STORAGE_CONN_STRING` | Local file storage (default) or an S3/GCS/Azure connection string. |
| `HBOX_BARCODE_TOKEN_BARCODESPIDER` | Optional Barcode Spider token for product lookup. |

See the upstream documentation for the full list:
<https://github.com/sysadminsmedia/homebox>.

## Ports and data

| | |
|---|---|
| Web UI | `http://<NAS-IP>:8144/` → container port `7745/tcp` |
| Data | `/Volume1/DockerAppData/homeboxdocker/data/` → `/data` |
| Database | `/Volume1/DockerAppData/homeboxdocker/data/homebox.db` (plus `-wal`/`-shm`) |
| Attachments | `/Volume1/DockerAppData/homeboxdocker/data/<group-uuid>/documents/` |
| Logs | `docker logs homeboxdocker` |

The container runs as uid/gid `1000:1000`. The data directory must be writable
by that user; the platform creates it for the application. The package sets
`umask 077` in the entrypoint so new files are private to uid 1000.

## Backup, update and removal

- **Backup:** copy `/Volume1/DockerAppData/homeboxdocker/data/` while the
  container is stopped, or use **Collection → Tools → Backups** to create an
  in-app ZIP and download it. For a consistent SQLite backup, stop the container
  first or use the in-app backup.
- **Update:** install the new version from App Center. The data directory is
  reused. Back up before a major update.
- **Remove:** uninstall the application and select **delete data** to remove
  the database and attachments. Docker packages have no uninstall hook, so the
  other option is to delete `/Volume1/DockerAppData/homeboxdocker/` in
  **File Manager** after uninstalling. A normal uninstall without data removal
  leaves the folder in place.

## Security and TLS

The App Center entry opens the UI over plain **HTTP** on port 8144. On a
trusted LAN that is the same exposure as any other LAN service, but passwords,
session cookies and inventory data are not encrypted in transit. Do not expose
port 8144 directly to the internet.

For remote access, terminate TLS at a reverse proxy or use a VPN. A minimal
Caddy example (run on the NAS or another host that can reach the NAS):

```caddyfile
homebox.example.com {
    reverse_proxy 127.0.0.1:8144
}
```

Then set `HBOX_OPTIONS_HOSTNAME=https://homebox.example.com` in the application
environment and make sure the proxy sends `X-Forwarded-Proto: https`. Homebox
sets the `Secure` attribute on its session cookies when it sees HTTPS. If you
use nginx, the equivalent directives are `proxy_set_header Host $host`,
`proxy_set_header X-Forwarded-Proto $scheme` and
`proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for`.

Other security properties of this package:

- non-root uid 1000, `cap_drop: [ALL]`, `no-new-privileges:true`,
- no privileged mode, no host network, no Docker socket,
- Argon2id password hashing and rate-limited login/registration,
- image pinned by tag and digest,
- no analytics or update check by default.

## Troubleshooting

| Symptom | What to do |
|---|---|
| Page does not open | Check the container: `docker ps -a \| grep homebox`. Check the port: `ss -tln \| grep 8144`. Check `docker logs homeboxdocker`. |
| Container restarts | `docker logs homeboxdocker` — the first lines name the failing path. A data folder owned by another user is the usual cause. |
| "unable to open database file" | The data directory is not writable by uid 1000. Check ownership of `/Volume1/DockerAppData/homeboxdocker/data`. |
| Forgot the owner password | If SMTP is not configured, reset it by deleting the account row is not supported. Restore a backup or use the API/database with care. Configure SMTP before you need password reset by e-mail. |
| Barcode lookup fails | The Open Facts/UPCitemdb services are public and may rate-limit. Lookups are optional and user-triggered. |
| Data seems gone after update | Make sure the data folder was kept. It lives at `/Volume1/DockerAppData/homeboxdocker/data/`. |
| Port 8144 is already in use | Another application uses the same port. The platform does not reserve ports; uninstall or stop the other application, or accept that the two cannot run together. |

## Repository layout

| Path | Purpose |
|---|---|
| `src/config.ini` | TOS application metadata (id, name, help URL, icon, port, version placeholders). |
| `src/homeboxdocker.lang` | 23-language store text. |
| `src/homeboxdocker.svg` | Transparent-background application icon. |
| `src/docker-compose.yml` | Single-service compose file with the embedded entrypoint. |
| `src/entrypoint.sh` | Generates the API-key pepper and drops to uid 1000. |
| `scripts/build.sh` | Stages the four package files, renders placeholders, runs `tools/verify.py` and packs the archive. |
| `scripts/build-dual.sh` | Builds both `x86_64` and `aarch64` archives and runs the official self-test. |
| `tools/verify.py` | Review-standards self-check used by the build. |
| `test/smoke.sh` | Functional smoke test (home page, status, registration, login, statistics). |
| `test/install-and-verify.sh` | On-device install/restart/data checks (requires root). |
| `docs/index.md` | This rendered help page (GitHub Pages). |
| `PRIVACY.md` | Privacy policy (also included below). |
| `NOTICE.md` | License, image and trademark notices. |
| `LICENSE` / `LICENSE-AGPL-3.0` | MIT packaging license and the upstream AGPL-3.0 text. |

## Build and verification

```bash
bash scripts/build-dual.sh 0.27.1-3
python3 stage.py work/homebox --timeout 300
python3 smoke.py work/homebox --timeout 300
```

The build runs `tools/verify.py` (archive layout, metadata, language coverage,
icon, compose rules, non-root user, no wildcard volumes, help URL policy) and
the official `TOSAppSelfTestingTool -c` on both archives.

## Support

Open an issue at <https://github.com/Moechz/homebox/issues> and include the NAS
model, TOS version, architecture (`x86_64` or `aarch64`) and the output of
`docker logs homeboxdocker`. Do not include inventory data, attachments,
passwords or API keys.

---

# Privacy policy

The complete privacy policy for this package follows.

## Privacy policy — Homebox Inventory for TerraMaster TOS (`homeboxdocker`)

**Last updated:** 2026-12-09
**Applies to:** the TerraMaster TOS 7 package `homeboxdocker`, version `0.27.1-3` and later, published by Moechz in the TerraMaster App Center.
**Upstream project:** <https://github.com/sysadminsmedia/homebox> (Homebox, AGPL-3.0)
**Package repository:** <https://github.com/Moechz/homebox>
**Contact:** <https://github.com/Moechz/homebox/issues>

This policy explains what the Homebox application stores, where it is stored,
how long it is kept, when anything leaves your NAS, and how you can access,
correct or delete it.

Homebox is a **self-hosted** application. It runs on your TerraMaster NAS in a
Docker container. The packager does not operate a server, does not receive your
inventory, attachments, account data or logs, and has no way to access your
NAS. For the data you enter, the data controller is **you**, the owner or
administrator of the NAS.

---

## 1. What the application stores

Homebox stores the inventory data you enter and the minimum state needed to run
it:

| Data | Where it is stored | Why |
|---|---|---|
| Account name, e-mail address, language and UI settings | SQLite database `homebox.db` | Lets you sign in and keeps your preferences. |
| Password | SQLite database `homebox.db` | Stored only as a salted **Argon2id** password hash, never as plain text. |
| Group/collection membership and role (owner, user, attachments) | SQLite database `homebox.db` | Separates inventories between users and controls who may edit or delete. |
| Items, locations, tags, custom fields, quantities, serial/model numbers, purchase and sold prices, warranty and maintenance records, notes | SQLite database `homebox.db` | This is the inventory you create. |
| Attachments — photos, documents, receipts and generated thumbnails | `<data>/<group-uuid>/documents/<hash>` on the NAS | Attachments are part of an item or location record. |
| External attachment links (a URL you paste) | SQLite database `homebox.db` | Stores the link, not a copy of the remote file. |
| API keys | SQLite database `homebox.db` | Stored as a hash plus metadata so scripts can authenticate. |
| Login sessions | SQLite database `homebox.db` | One row per active session with an expiry time. |
| Password-reset tokens | SQLite database `homebox.db` | Single-use, one-hour tokens for the optional e-mail reset flow. |
| Backups and collection exports created in the UI | The same data directory | Lets you download a backup you explicitly requested. |
| Container logs | Docker's log store for the container | Operational messages such as start-up, migrations, authentication warnings and errors. |
| Session cookie (`hb.auth.token`) and attachment-token cookie | Your browser | Keep you signed in. The session cookie is `HttpOnly` and `SameSite=Lax`; both become `Secure` when the UI is served over HTTPS. |

Homebox does **not** create advertising profiles, does not use tracking pixels,
does not embed third-party analytics or fonts in its pages, and does not ask for
your address, phone number, payment details or government identifiers.

### Optional data you may add

You can optionally configure OIDC single sign-on, SMTP e-mail, notification
URLs, barcode lookups, an external Meilisearch server, cloud object storage or
an OpenTelemetry collector. Those features store the configuration and,
depending on the feature, the data described in §4. They are **off by default**
unless you configure them.

---

## 2. Where the data is stored

- **On the NAS (persistent):**
  `/Volume1/DockerAppData/homeboxdocker/data/`
  - `homebox.db` plus its SQLite `-wal` and `-shm` files,
  - `<group-uuid>/documents/<hash>` for attachments and thumbnails,
  - exports and backups you create,
  - `api_key_pepper` — a random 48-byte secret generated on first start and
    kept at mode `0600`. It is used to derive API-key hashes; rotating it
    invalidates existing API keys.
- **Inside the container:** `/data` is the same directory, bind-mounted from the
  host path above. The container runs as uid/gid `1000:1000` with
  `cap_drop: [ALL]` and `no-new-privileges`.
- **In the image:** the Homebox binary and the embedded web UI. The image is
  read-only for the service.
- **In your browser:** the session cookies described above. No inventory data
  is written to `localStorage` or `sessionStorage` by the package.

Everything the service writes stays under
`/Volume1/DockerAppData/homeboxdocker/`. It does not write to shared folders or
to other applications' data directories.

---

## 3. Does data leave the NAS?

**No, not by default.** This package disables the two upstream phone-home
features:

- `HBOX_OPTIONS_GITHUB_RELEASE_CHECK=false` — the upstream default is `true`,
  which performs an hourly `GET` to GitHub to look for a newer release,
- `HBOX_OPTIONS_ALLOW_ANALYTICS=false` — the upstream default is already
  `false`, and the package sets it explicitly.

After the image has been pulled, the package makes **no outbound request** on
its own. There is no crash reporting, no advertising SDK and no telemetry
endpoint in the default configuration.

The only network traffic that occurs in the default configuration is:

1. **Image pull/update** — the NAS downloads
   `sysadminsmedia/homebox:0.27.1` from Docker Hub when the application is
   installed or updated. Docker Hub sees the NAS's IP address and the requested
   image. This is ordinary container-registry traffic and is not controlled by
   Homebox.
2. **Your browser ↔ the NAS** on port 8144, over the LAN. This traffic is
   plain HTTP by default and is not sent anywhere else. See §7.

If you enable an optional feature, the traffic listed in §4 occurs only when
that feature is used.

---

## 4. Third-party endpoints (optional or user-triggered)

The table lists every third-party endpoint referenced by Homebox and this
package. "Default" means the package configuration shipped by Moechz. The last
group is entirely under your control and is only contacted if you configure it.

| Endpoint | Data sent | Destination / region | When |
|---|---|---|---|
| `registry-1.docker.io` / Docker Hub (`sysadminsmedia/homebox`) | NAS IP address, requested image tag or digest, Docker client user agent | Docker Inc., United States | Install or update of the container image. **Default.** |
| `api.github.com/repos/sysadminsmedia/homebox/releases/latest` | NAS IP address, `User-Agent: Homebox-Version-Checker` | GitHub Inc., United States | **Disabled by default.** Only if you set `HBOX_OPTIONS_GITHUB_RELEASE_CHECK=true`; then hourly. |
| `a.sysadmins.zone/api/event` (upstream analytics) | Homebox version and build, host OS, platform/family/version, kernel architecture, virtualisation type, uptime, and the NAS IP address observed by the server | Upstream project `sysadmins.zone` (region not specified by upstream) | **Disabled by default.** Only if you set `HBOX_OPTIONS_ALLOW_ANALYTICS=true`; then around midnight UTC. |
| `world.openfoodfacts.org`, `world.openbeautyfacts.org`, `world.openproductsfacts.org` | The barcode/EAN you search for, an optional contact address if `HBOX_BARCODE_OPEN_FOOD_FACTS_CONTACT` is set, and the NAS IP address | Open Food Facts / Open Beauty Facts / Open Products Facts, France (EU) | Only when a signed-in user uses **Search from barcode**. Not called on start-up. |
| `images.openfoodfacts.org`, `images.openbeautyfacts.org`, `images.openproductsfacts.org` | Image URL, NAS IP address | Same Open Facts projects, France (EU) | Only when a barcode lookup returned an image and the server fetches it for preview. |
| `api.upcitemdb.com/prod/trial/lookup?upc=…` | The barcode/EAN, NAS IP address | UPCitemdb, United States | Only when a signed-in user uses **Search from barcode**. |
| `api.barcodespider.com/v1/lookup?upc=…` | The barcode/EAN, your Barcode Spider API token, NAS IP address | Barcode Spider, United States | Only if you set `HBOX_BARCODE_TOKEN_BARCODESPIDER` and a user searches a barcode. |
| Your OIDC issuer (URL you configure) | OIDC authorisation code, ID token, e-mail, subject and display name | The identity provider you choose; region chosen by you | Only if you enable OIDC and a user signs in with it. |
| Your SMTP server (host/port you configure) | Recipient e-mail address, password-reset link, message headers | The mail server you choose; region chosen by you | Only if you configure SMTP and a user requests a password reset or an invitation e-mail. |
| Notification URLs you add (ntfy, Gotify, Discord, Slack, webhook, e-mail, …) | Maintenance title and date, item/group names, and the URL's own credentials | The service you choose; region chosen by you | Only when a maintenance notification is due and you configured a notifier. |
| Your Meilisearch server (`HBOX_SEARCH_MEILISEARCH_HOST`) | Item/location/tag text used for indexing and search, API key if set | The server you choose; region chosen by you | Only if `HBOX_SEARCH_DRIVER=meilisearch`. The default is the local database. |
| Your S3/GCS/Azure bucket (`HBOX_STORAGE_CONN_STRING`) | Attachments and exports | The storage account you choose; region chosen by you | Only if you replace the default local file storage. |
| Your OpenTelemetry collector (`HBOX_OTEL_*`) | Traces, metrics and logs from the service | The collector you choose; region chosen by you | Only if you enable OpenTelemetry. |

Links to `homebox.software`, `discord.gg`, `discord.homebox.software`,
`github.com/sysadminsmedia/homebox` and similar pages are ordinary navigation
links in the UI. They are not contacted until you click them, and then your
browser talks directly to that site under its own privacy policy.

The package does **not** use Google Fonts, a JavaScript CDN, Gravatar, social
login buttons, advertising networks or any other hidden third-party asset.

---

## 5. Retention period

| Data | Retention |
|---|---|
| Inventory, locations, tags, custom fields, attachments, maintenance and warranty records | Kept until you delete the record, delete the group, or delete the data directory. There is no automatic expiry. |
| Account name, e-mail and settings | Kept until you delete the account in **Profile → Delete account** or remove the data directory. |
| Login sessions | Normal session: **7 days**. "Stay logged in": **28 days**. Removed on logout; expired rows may remain until the next cleanup or until you delete the account. |
| Password-reset tokens | **1 hour**, single-use. |
| API keys | Until you revoke them or their configured expiry passes. |
| Exports/backups created in the UI | Until you delete them in the UI or remove the data directory. |
| Container logs | According to your Docker logging driver and rotation settings. The package does not add a separate log file. |
| Browser cookies | Until they expire or you clear them; deleting the account or logging out invalidates the server-side session. |

The packager keeps **no copy** of any of this data.

---

## 6. Your rights and how to exercise them

Because the data is on your own NAS, you exercise these rights directly:

- **Access / portability** — sign in and browse the inventory. Use
  **Tools → Import/Export** to download CSV, or **Backups** to create a ZIP of
  the collection (database rows and attachments). The REST API also exposes the
  data to an authenticated user.
- **Correction** — edit items, locations, tags, attachments and your profile in
  the UI, or use the API.
- **Deletion** — delete individual items, locations and attachments in the UI;
  delete your account in **Profile → Delete account**; or uninstall the
  application with **delete data** selected. You can also delete
  `/Volume1/DockerAppData/homeboxdocker/` in **File Manager**. Docker packages
  have no uninstall hook, so the folder is the authoritative deletion channel.
- **Restriction / objection** — there is no packager-side processing to
  restrict. You can stop all outbound traffic by leaving the optional features
  in §4 disabled.
- **Complaint** — contact the packager through
  <https://github.com/Moechz/homebox/issues>. Do not include inventory data,
  attachments, passwords or API keys in an issue.

If you are a member of someone else's Homebox group rather than the NAS owner,
ask the group owner or NAS administrator to correct or delete the data; the
packager cannot reach it.

---

## 7. Security measures and the HTTP caveat

- The container runs as uid/gid `1000:1000`, with `cap_drop: [ALL]`,
  `no-new-privileges:true`, no privileged mode, no host network and no Docker
  socket.
- Passwords are hashed with Argon2id. Login timing is equalised for unknown
  accounts. Login and registration endpoints are rate-limited.
- Session cookies are `HttpOnly` and `SameSite=Lax`; they gain `Secure` when
  the UI is served over HTTPS. The API-key pepper is a random 48-byte secret
  stored at mode `0600`.
- The entrypoint uses `umask 077`, so new database, attachment and export files
  are created private to uid 1000.
- The image is pinned by tag **and** digest in `docker-compose.yml`, and the
  package is built deterministically.
- **Plain HTTP:** the App Center entry opens `http://<NAS-IP>:8144/`. On a
  trusted LAN this is the same exposure as any other LAN service, but passwords,
  session cookies and inventory data are not encrypted in transit. Do **not**
  map port 8144 directly to the internet. For remote access, put the container
  behind a TLS reverse proxy (for example Caddy, nginx or Traefik with a
  certificate) or use a VPN such as Tailscale/WireGuard. When TLS terminates at
  a reverse proxy, set `HBOX_OPTIONS_HOSTNAME` to the public HTTPS URL and make
  sure the proxy forwards `X-Forwarded-Proto: https` so cookies become
  `Secure`. See the help page for a sample Caddy configuration.

No service can promise absolute security. Keep TOS and DockerEngine updated,
restrict who can reach port 8144, and keep offline backups of the data
directory.

---

## 8. Changes to this policy

This policy is versioned with the package. Material changes are listed in
`CHANGELOG.md` and published in the same GitHub Pages help document that the
application's **Help** link opens. The "Last updated" date at the top is
changed whenever the policy changes.

---

## 9. Contact

- Privacy and data-rights requests:
  <https://github.com/Moechz/homebox/issues>
- Upstream project (Homebox software, not this package):
  <https://github.com/sysadminsmedia/homebox>
- TerraMaster App Center review team:
  <https://developer.terra-master.com>

Please do not send inventory data, attachments, passwords or API keys in a
public issue.
