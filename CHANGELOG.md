# Changelog

All notable user-visible changes to the Homebox Inventory TOS application package.

## 0.27.1-3 — 2026-12-09

Remediation of the App Center listing review for `0.27.1-2` (on-hold notice,
12 non-conforming items). The upstream application is still Homebox `0.27.1`;
no newer upstream release exists at the time of this package.

### Changed
- **P3 — duplicate display name.** The App Center name is now **Homebox
  Inventory** in `src/config.ini`, `tosapp.json` and every language section, so
  it can be told apart from the other Homebox listings.
- **C10 — repository and directory compliance.** README now documents the
  repository layout, install/first login, data and uninstall, privacy, notices,
  build and verification. The repository remains public.
- **C2 — intellectual property.** Added `NOTICE.md` (upstream license, image
  tag and digest, trademark attribution, packaging license) and the complete
  upstream AGPL-3.0 text as `LICENSE-AGPL-3.0`. `tosapp.json` now records
  `license = AGPL-3.0`, `upstream_license = AGPL-3.0` and
  `packaging_license = MIT`.
- **C3/C4/C5 — privacy policy.** Added `PRIVACY.md` and a rendered GitHub Pages
  help document at <https://moechz.github.io/homebox/> covering what is stored,
  where, retention, user rights, security measures, third-party sharing and the
  deletion channel. Both `src/config.ini.help` and `tosapp.json.help` point at
  the rendered page (not a `github.com/.../blob|tree|raw/` source page).
- **C6/C8 — data collection and third-party endpoints.** The package now sets
  `HBOX_OPTIONS_GITHUB_RELEASE_CHECK=false` (the upstream default is an hourly
  GitHub call) and `HBOX_OPTIONS_ALLOW_ANALYTICS=false`. `PRIVACY.md` has the
  full endpoint table with the data sent, destination, region and trigger for
  every optional integration (OIDC, SMTP, notifiers, barcode lookup,
  Meilisearch, S3/GCS/Azure, OpenTelemetry).
- **C7 — user data rights.** The policy documents access, correction,
  portability and deletion, including the in-app account deletion, data-folder
  deletion and uninstall-with-data-removal channels.
- **C9 — description accuracy.** Rewrote the English, Simplified Chinese and
  Traditional Chinese descriptions to the delivered features. The zh-cn and
  zh-hk text no longer points at `beaverhabitsdocker`. All language values are
  free of ASCII semicolons and stay within the 512-character limit.
- **G7 — icon.** Replaced the solid-background icon with a transparent
  background SVG.
- **G8 — plain HTTP.** Documented the LAN-only HTTP access path and the TLS
  reverse-proxy / VPN requirement in the README, help page, privacy policy and
  the `important` field. No TLS terminator was added inside the package, so the
  App Center entry remains `http://<NAS-IP>:8144/` and the limitation is
  explicitly disclosed.
- **T1 — CVE remediation note.** The image is pinned by tag and digest. An OSV
  review of the Go dependencies in the image found no newer upstream release
  than `0.27.1`; see the separate section below for the advisory list and
  reachability assessment. The package does not claim those upstream
  advisories are fixed.

### Added
- `test/smoke.sh` — functional smoke test: home page, `/api/v1/status`,
  registration, login, `/api/v1/users/self` and `/api/v1/groups/statistics`.
- `smoke.yml` — generic smoke-page checks.
- `docs/index.md` — rendered help page and complete privacy policy.
- `PRIVACY.md`, `NOTICE.md`, `LICENSE-AGPL-3.0`.

### Security / packaging
- `src/docker-compose.yml`: image pinned to
  `sysadminsmedia/homebox:0.27.1@sha256:9d0b64776c694f018c0ca06faf52105a33ca376024f46bb58e6ab0e2b728bb61`,
  added `security_opt: [no-new-privileges:true]` and `cap_drop: [ALL]`, and
  healthcheck now probes `/api/v1/status`.
- `src/entrypoint.sh`: `umask 077`, pepper file forced to mode `0600`.
- Removed the stale `probe` block (it referenced `beaverhabits`) and the
  dangling `entrypoint_file` field from `tosapp.json`.

### T1 — advisory review (no upstream fix available)

The image was built on 2026-10-23 from Homebox `0.27.1` (Go 1.27.3, Alpine
3.24.3). OSV was queried for all 209 Go modules embedded in `/app/api` and for
all 44 Alpine packages. The Alpine packages have no OSV advisories. The Go
modules have six advisories, two of which are high or critical:

| Advisory | Severity | Package | Fixed in | Reachability in this package |
|---|---|---|---|---|
| CVE-2026-111497 / GO-2026-6888 | Critical 9.8 | `github.com/andybalholm/brotli` 1.2.6 | 1.2.7 | Linked only through the Meilisearch client. Homebox uses the SQLite database search driver by default; Meilisearch is opt-in. The vulnerable decoder runs only on a brotli-encoded response from the Meilisearch server the administrator configured. |
| CVE-2026-116587 / GHSA-mgcc-cww5-fp2q | High 7.5 | `github.com/go-jose/go-jose/v4` 4.1.5 | 4.1.6 | Used by `coreos/go-oidc` for OIDC ID-token/JWK verification. OIDC is disabled by default and only initialised when `HBOX_OIDC_ISSUER_URL` and client credentials are configured. |
| CVE-2026-78661 / GO-2026-6860 | High 7.5 | `golang.org/x/net` 0.61.0 (`html` package) | 0.62.0 | The `x/net/html` package is not imported by Homebox; the module is present only for other `x/net` packages. No HTML parser is exposed by the service. |
| CVE-2026-97045 / GO-2026-6866 | Medium 6.1 | `golang.org/x/net` 0.61.0 (`html` package) | 0.62.0 | Same as above, not reachable. |
| CVE-2026-97054 / GO-2026-6859 | Medium 5.9 | Go standard library `net/http` 1.27.3 | 1.27.4 | `MaxBytesReader` is used on upload endpoints. The race requires concurrent body reads and response-header writes. An upstream rebuild with Go 1.27.4 is required to remove it. |
| GHSA-w67g-5rqw-f597 | Medium | `github.com/gorilla/websocket` 1.5.3 | 1.5.4-0.20240701034025-d67f41855da4 | The weak mask-key PRNG is used by the client side of the library. Homebox uses the server-side `Upgrader` for its authenticated event socket; it does not dial out to arbitrary WebSocket servers. |

The package layer cannot rebuild the upstream image (only Docker Hub images
are accepted) and no upstream release newer than `0.27.1` exists. The
mitigations are: keep the optional OIDC/Meilisearch integrations disabled
unless needed, keep the image pinned by digest, restrict network access to port
8144, and upgrade as soon as upstream publishes a release built with the fixed
modules. This is recorded here and in the submission remarks, and the package
makes no claim that these advisories are fixed.

## 0.27.1-1 — 2026-11-14

### Added
- First release. Homebox (`sysadminsmedia/homebox:0.27.1`, Docker Hub official image, unmodified)
  packaged as a TOS 7 Docker application, published on port 8144 and running
  as a non-root user (1000:1000).
- Persistent data is kept under `/Volume1/DockerAppData/homeboxdocker/`.
