# Notices and attributions — Homebox Inventory for TerraMaster TOS

This repository contains an independent **community package** that installs the
upstream Homebox application in the TerraMaster TOS 7 App Center. It is not an
official Homebox release and is not affiliated with the Homebox authors or with
TerraMaster.

## Upstream application

- **Name:** Homebox — "A continuation of HomeBox the inventory and organization
  system built for the Home User"
- **Source:** <https://github.com/sysadminsmedia/homebox>
- **Release used:** `v0.27.1` (tag `v0.27.1`, commit
  `1fd28822634a3d5935c002d569559ef46530d4a0` as recorded in the image label)
- **License:** **GNU Affero General Public License v3.0 (AGPL-3.0)**
- **Copyright:** Copyright (C) the Homebox contributors. All rights reserved by
  their respective owners.
- **License text:** the complete AGPL-3.0 text is included in
  [`LICENSE-AGPL-3.0`](LICENSE-AGPL-3.0). The upstream project's own `LICENSE`
  file is the authoritative copy.

The container image is pulled from Docker Hub and is **not redistributed** by
this repository. The image contains the AGPL-3.0 Homebox binary and web UI. If
you redistribute the image or a modified version, you must comply with the
AGPL-3.0, including the source-offer and network-use provisions. The complete
corresponding source is available at the upstream repository and tag above.

## Container image

- **Reference:** `sysadminsmedia/homebox:0.27.1`
- **Pinned digest:** `sha256:9d0b64776c694f018c0ca06faf52105a33ca376024f46bb58e6ab0e2b728bb61`
- **Registry:** Docker Hub (`registry-1.docker.io`), official upstream image,
  used unmodified
- **Platforms:** the Docker Hub manifest is a multi-architecture OCI index with
  `linux/amd64` and `linux/arm64` entries. The package is built for `x86_64`
  and `aarch64` and uses the same pinned index digest for both.
- **Base image:** Alpine Linux 3.24.3 (as reported by `/etc/os-release` inside
  the image).

No upstream source code is modified by this repository. The package adds only
the four TOS metadata/compose files, the help and privacy documents, and the
non-root entrypoint wrapper.

## Trademarks

"Homebox", the Homebox logo and the names of the upstream project are the
property of their respective owners. "TerraMaster" and "TOS" are trademarks of
TerraMaster. All other product names, logos and brands are the property of
their respective owners.

This package uses the Homebox name only to describe the software it installs
and to identify the upstream project. It does not claim endorsement by,
sponsorship from, or affiliation with the Homebox authors or TerraMaster.

## This package

- **Packaging, TOS metadata, compose file, entrypoint wrapper, documentation:**
  Copyright (C) 2026 Moechz.
- **License:** **MIT** — see [`LICENSE`](LICENSE).
- **Repository:** <https://github.com/Moechz/homebox>

The MIT license applies only to the packaging files authored for this
repository. It does not apply to the upstream Homebox software or to the
container image, which remain under AGPL-3.0 and their own component licenses.

## Third-party components in the image

The upstream image includes the Homebox Go backend and the embedded frontend,
plus Alpine Linux packages and Go module dependencies. Their licenses are
declared in the upstream repository and in the image's package metadata; they
include AGPL-3.0 (Homebox), MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0 and
MPL-2.0 components. The Alpine package database inside the image
(`/lib/apk/db/installed`) lists every OS package and its license.

The package does **not** add any third-party binary, JavaScript library, font,
icon set or analytics SDK. The icon in `src/homeboxdocker.svg` is an original
drawing created for this package.

## TerraMaster tooling

`TOSAppSelfTestingTool` is an official TerraMaster utility, redistributed here
unmodified for local package validation. It is not part of the installed
application and is not covered by the MIT license above.

## Vulnerability and dependency notes

The image tag and digest are pinned so that a review and a user install the
same bytes. The package's `CHANGELOG.md` records the OSV review of the Go
dependencies and the reachability assessment for the advisories that remain in
the upstream image. The package does not claim that those upstream advisories
are fixed; they can only be fixed by a newer upstream image.
