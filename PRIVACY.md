# Privacy policy — Homebox Inventory for TerraMaster TOS (`homeboxdocker`)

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
