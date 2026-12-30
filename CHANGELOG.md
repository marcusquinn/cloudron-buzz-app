# Changelog

<!-- markdownlint-configure-file { "MD024": { "siblings_only": true } } -->

## [Unreleased]

## [0.3.9] - 2026-12-30

### Changed

- Update the supported Buzz desktop release to `1.0.23` (GH#189). The relay is
  unchanged: `1.0.23` pins the same relay revision as `1.0.22`, and the
  published `0.3.8` catalog manifest digest is recorded in
  `test/published-catalog-manifests.sha256`.

## [0.3.8] - 2026-12-24

### Changed

- Update the supported Buzz desktop release to `1.0.22` (GH#186). The relay is
  unchanged: `1.0.22` pins the same relay revision as `1.0.21`, and the
  published `0.3.7` catalog manifest digest is recorded in
  `test/published-catalog-manifests.sha256`.

## [0.3.7] - 2026-12-20

### Changed

- Update the Cloudron base image to `6.0.2` (GH#180). The Buzz relay is
  unchanged.

## [0.3.6] - 2026-12-19

### Changed

- Track Buzz desktop and mobile release `1.0.21` (GH#177): update the pinned
  Buzz relay image to `sha-b396029` (`sha256:a87ced55...`), the exact relay
  revision (`b396029f...`) Buzz `1.0.21` is built against. The published
  `0.3.5` catalog manifest digest is recorded in
  `test/published-catalog-manifests.sha256`.

## [0.3.5] - 2026-12-16

### Changed

- Update the supported Buzz desktop release to `1.0.19` (GH#174). The relay is
  unchanged: `1.0.19` pins the same relay revision as `1.0.18`, and the
  published `0.3.4` catalog manifest digest is recorded in
  `test/published-catalog-manifests.sha256`.

## [0.3.4] - 2026-12-15

### Changed

- Update the supported Buzz desktop release to `1.0.18` (GH#171). The relay is
  unchanged: `1.0.18` pins the same relay revision as `1.0.17`, and the
  published `0.3.3` catalog manifest digest is recorded in
  `test/published-catalog-manifests.sha256`.

## [0.3.3] - 2026-12-13

### Changed

- Track Buzz release `1.0.17` (GH#166). Update the pinned Buzz relay image to
  `sha-1d7cca8` (`sha256:3cf82554...`), the exact relay revision (`1d7cca83...`)
  that Buzz `1.0.17` pins in `src-tauri/Cargo.toml`, and record the published
  `0.3.2` catalog manifest digest in `test/published-catalog-manifests.sha256`.

## [0.3.2] - 2026-12-10

### Changed

- Update the supported Buzz desktop release to `1.0.14` (GH#163). The relay is
  unchanged: `1.0.14` pins the same relay revision as `1.0.11`.

## [0.3.1] - 2026-12-02

### Changed

- Update the supported Buzz desktop release to `1.0.11` (GH#158). The relay is
  unchanged: `1.0.11` pins the same relay revision as `1.0.10`.

## [0.3.0] - 2026-12-01

### Added

- Opt-in mobile push through Block's public Buzz push gateway (GH#151).
  `buzz-ctl push-enable`, `push-disable`, and `push-status` manage it. When
  enabled, the relay sets `BUZZ_PUSH_ENABLED=true` with the exact gateway URL
  that upstream's `deploy/compose` template pins
  (`https://push.buzz.xyz/v1/deliveries/apns`) and advertises `buzz-push-v1`
  in NIP-11. Push stays off by default.

### Changed

- Track Buzz release `1.0.10` (GH#155). Update the pinned Buzz relay image to
  `sha-e21606b` (`sha256:aa7c6623...`), the exact relay revision that Buzz
  `1.0.10` pins. Upstream's SLSA provenance and deployment-eligibility
  attestations were verified for this index and revision. The relay
  environment variable set is unchanged from `c0ce498`.
- `buzz-ctl admin-status` and `push-status` read NIP-11 with the app domain as
  the request host, because the relay binds discovery to the community mapped
  to that host.

### Security

- The relay launcher ignores `BUZZ_PUSH_ENABLED`,
  `BUZZ_PUSH_GATEWAY_DELIVERY_URL`, `BUZZ_PUSH_EXECUTOR_KEY_ID`, and
  `BUZZ_PUSH_GATEWAY_TIMEOUT_MS` from the container environment, so
  `cloudron env set` cannot enable push or redirect deliveries to another
  gateway.

### Upgrade notes

- The relay auto-applies migrations `0093`-`0105` at first start, including
  upstream's foreign-key drops and the community-artifact expand/contract
  sequence. Upstream's ordering requirements cover fleets where older relays
  keep serving during the rollout; this package runs one relay, which Cloudron
  stops before the new version starts, so updating directly from 0.2.2 is safe.
  Cloudron's pre-update backup is the rollback path; do not downgrade the app
  without restoring that backup.

## [0.2.2] - 2026-11-21

### Changed

- Track Buzz desktop release `1.0.6`. The relay is unchanged: `1.0.6` pins the
  same relay revision as `1.0.5`.

## [0.2.1] - 2026-11-18

### Added

- Opt-in deployment-admin dashboard on a dedicated Cloudron alias domain
  (GH#142). The manifest enables `multiDomain`; `buzz-ctl admin-enable
  <alias>`, `admin-disable`, and `admin-status` manage it. The admin API always
  uses NIP-98 authentication, with owner-fallback Operator access.
- `buzz-ctl feedback-list [--limit 1-1000]` lists in-app product feedback,
  which goes to the deployment operator rather than the Buzz team.

### Changed

- Track Buzz desktop release `1.0.5`. The relay is unchanged: `1.0.5` pins the
  same relay revision as `1.0.4`.

### Security

- The relay launcher ignores `BUZZ_ADMIN_HOST`, `BUZZ_ADMIN_AUTH`, and
  `BUZZ_ADMIN_TOKEN` from the container environment. Previously,
  `cloudron env set` could enable the unauthenticated admin mode on the public
  relay. The admin host is honoured only while it remains a Cloudron alias of
  the app.

## [0.2.0] - 2026-11-17

### Changed

- Track Buzz 1.x desktop releases from
  [block/buzz-app](https://github.com/block/buzz-app). `upstreamVersion` is now
  the supported desktop release (`1.0.4`) instead of a legacy `desktop-v0.5.x`
  hybrid, so the upstream monitor compares like with like. The legacy
  `block/buzz` `desktop-v*` stream only carries the Buzz 0.X app.
- Update the pinned Buzz relay image to upstream `main` commit `c0ce498`
  (`sha256:581f5067...`), a qualified image with upstream SLSA provenance and
  deployment-eligibility attestations. It contains relay revision `630922a`,
  which Buzz desktop `v1.0.4` pins for its audio client and bundled CLI; the
  previous relay was 97 commits older than that revision.
- `test/verify-buzz-image.sh` reads the relay revision pinned by the tracked
  Buzz app release and checks that the image revision contains it.
- Upstream adds optional `BUZZ_WORKFLOW_AGENT_MENTIONS`,
  `BUZZ_MULTI_COMMUNITY_RELAY` and `BUZZ_MEDIA_READ_MODE` settings whose
  defaults keep current behavior. No `start.sh`, supervisor or `buzz-ctl`
  change is needed.
- Record the published 0.1.28 catalog manifest and drop its temporary
  `packagerUrl` test exception.

### Upgrade notes

- The relay auto-applies migrations `0086`-`0092` at first start, including
  upstream's trigger-retirement migrations (`0089`-`0091`). Upstream requires a
  stop build only for fleets where older relays keep serving during the
  rollout; this package runs one relay, which Cloudron stops before the new
  version starts, so updating directly from 0.1.28 is safe. Cloudron's
  pre-update backup is the rollback path; do not downgrade the app without
  restoring that backup.

## [0.1.28] - 2026-11-06

### Changed

- Update the pinned Buzz relay image to upstream `main` commit `2cd40ba`
  (`sha256:1155b29c...`), after `desktop-v0.5.28`. The relay now advertises
  `nip-cl` in NIP-11 `supported_extensions`, so current Buzz desktop builds stop
  showing "This community's relay does not support channel labels or system
  channels yet."
- `test/verify-buzz-image.sh` now checks that the pinned image revision contains
  the upstream NIP-CL relay commit, since no release tag does yet.
- Upstream added Postgres statement timeout defaults, partition-manager
  settings and NIP-FI/membership-snapshot flags, all optional and defaulting to
  off or safe values. No `start.sh`, supervisor or `buzz-ctl` change is needed.

## [0.1.27] - 2026-11-04

### Removed

- Remove the bundled PGSTY Silo (MinIO) server, the `mcli` client, their AGPL
  notices, `run-minio.sh`, and the one-time Silo-to-RustFS migration. RustFS is
  now the only object store.
- Remove `buzz-ctl storage-migrate`.

### Changed

- Replace `mcli` bucket setup with SigV4-signed `curl` requests. Credentials are
  read from a private curl config file, never process arguments. Startup checks
  that the `buzz-data` bucket rejects anonymous requests.
- Startup refuses to start the relay when legacy Silo objects were never
  migrated (no record, or a `failed` record), or when the storage record cannot
  be read. The log explains recovery: restore
  the pre-update backup, update to 0.1.26 (the last release with Silo), confirm
  `storage-status` reports `migrated`, then update again. Cloudron manifests
  cannot require an intermediate version, so this check runs at startup.

### Added

- `buzz-ctl storage-purge-legacy [--confirm]` deletes the retained
  `/app/data/minio` directory and its unused Silo credential files. It runs only
  when storage state is `migrated` or `not-needed`, and only with `--confirm`.
  A confirmed rerun also removes credential files left behind after the
  directory is gone. Startup never deletes legacy data.

## [0.1.26] - 2026-11-04

### Changed

- Upgrade the pinned Buzz relay binaries and web assets from `desktop-v0.5.23`
  to `desktop-v0.5.27` using the qualified release-parent image.
- Refresh registry-inspected image digests and upstream provenance, verifying
  that the image revision is the immediate ancestor of the release tag.
- Stop setting `BUZZ_REQUIRE_MEDIA_GET_AUTH`; Buzz 0.5.27 no longer reads it and
  always requires Blossom authorization plus relay membership for media reads.

## [0.1.25] - 2026-11-02

### Changed

- Set `packagerUrl` to this repository so the Community Apps Package link opens it.
  ca.cloudron.io builds the Package link (and the "By" link) from `packagerUrl`
  and ignores `packageUrl`, so the 0.1.24 change had no visible effect
  (marcusquinn/aidevops#36428). `packageUrl` and `minBoxVersion` 10.0.0 are unchanged.
- No change to the app; Buzz stays at 0.5.23.

## [0.1.24] - 2026-11-01

### Changed

- Set `packageUrl` so the Community Apps Package button opens this repository;
  `packagerUrl` still links the maintainer (issue #108).
- Require Cloudron 10.0.0 (`minBoxVersion`). Cloudron 9 rejects `packageUrl`
  anywhere in `CloudronVersions.json`, so 9.x servers can no longer read this
  catalog. Buzz stays at 0.5.23; no app change.

## [0.1.23] - 2026-10-27

### Changed

- Upgrade the runtime to digest-pinned Cloudron base 6.0.1 with the patched CA
  bundle and shared MIME data, retaining the
  existing Cloudron 9.1.0 minimum and exact base-image provenance check.

## [0.1.22] - 2026-10-13

### Added

- Checksum-pinned RustFS 1.0.1 as the loopback-only private object store.
- Automatic S3 copy migration from Silo with matching key, size and count
  verification, failure fallback and retry, plus `storage-status` and
  `storage-migrate` administration commands.
- A transition window of a few releases retaining Silo and legacy objects for
  downgrade access to pre-migration data. Later removal requires a separate release.

## [0.1.21] - 2026-10-13

### Fixed

- Restore buildability after upstream MinIO community image withdrawal using
  digest-pinned PGSTY Silo `RELEASE.2026-09-16T00-00-00Z` and its bundled `mcli`.
- Retain the existing storage directory, credentials, health routes, and private
  `buzz-data` bucket without migration; keep the Buzz upstream version unchanged.
- Bundle Silo's AGPL licence, credits, and notice files and document provenance.

## [0.1.20] - 2026-09-13

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.18` to
  `desktop-v0.5.23`, including verified ACP relay events, bounded agent
  scheduling, richer agent context, and desktop interaction refinements.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.
- Pull the unchanged digest-pinned MinIO artifacts from their available
  official Quay repositories after their Docker Hub repositories became
  unavailable.

## [0.1.19] - 2026-08-25

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.17` to
  `desktop-v0.5.18`, including desktop reliability, workflow, and
  project-navigation improvements.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.

## [0.1.18] - 2026-08-19

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.14` to
  `desktop-v0.5.17`, including desktop authorization, presence, and performance
  fixes plus the upstream `h2` security update.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.

## [0.1.17] - 2026-08-16

### Changed

- Clarify that **Not a member yet** is expected during first-owner setup and
  document the local Cloudron CLI fallback when the Web Terminal cannot connect.
- Reinforce that owner promotion accepts only a public `npub` or hexadecimal
  public key, never an `nsec` or another private key.

## [0.1.16] - 2026-08-16

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.10` to
  `desktop-v0.5.14`, including the upstream release automation update.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.

## [0.1.15] - 2026-08-12

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.9` to
  `desktop-v0.5.10`, including relay ingest-worker resilience, PostgreSQL
  tracing, and desktop performance and reliability improvements.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.

## [0.1.14] - 2026-08-11

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.8` to
  `desktop-v0.5.9`, including private-channel invitation restoration, bounded
  desktop storage caches, and agent reliability improvements.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.

## [0.1.13] - 2026-08-10

### Fixed

- Run the pinned, stateless Buzz device-pairing relay on loopback and expose
  only its `/pair` WebSocket route through a package-owned nginx proxy.
- Advertise the dedicated pairing URL through the main relay's NIP-11 document,
  preventing Buzz desktop from falling back to an unsupported main-relay route.

## [0.1.12] - 2026-08-10

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.7` to
  `desktop-v0.5.8`, including the unified agent-creation workflow and desktop
  reliability refinements.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.
- Upgrade the final Cloudron runtime base to the currently supported 5.1.0
  digest required by package release validation.

## [0.1.11] - 2026-08-08

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.4` to
  `desktop-v0.5.7`, including authenticated media reads, managed-agent relay
  events, and client reliability fixes.
- Verify the immutable relay image revision as the immediate ancestor of the
  upstream release tag, whose release-only commit has no separate container.

## [0.1.10] - 2026-08-04

### Changed

- Upgrade the pinned Buzz relay and web assets from `desktop-v0.5.3` to
  `desktop-v0.5.4`, including upstream relay, Git, storage, shared-compute, and
  client refinements.
- Refresh the immutable image, release-tag, and OCI revision provenance checks.

## [0.1.9] - 2026-08-01

### Changed

- Upgrade the pinned Buzz relay and web assets from `v0.5.2` to
  `desktop-v0.5.3`, including upstream relay, Git, storage, shared-compute, and
  client reliability refinements.
- Refresh the immutable image, release-tag, and OCI revision provenance checks.

## [0.1.8] - 2026-07-31

### Changed

- Upgrade the pinned Buzz relay and web assets from `v0.5.0` to `v0.5.2`,
  including upstream community-invite, shared-agent, and client reliability
  refinements.
- Refresh the immutable image, release-tag, and OCI revision provenance checks.

## [0.1.7] - 2026-07-28

### Added

- Add guarded main-branch publication that builds a public, immutable
  `linux/amd64` GHCR image, generates the catalog entry with the Cloudron CLI,
  and atomically publishes the catalog commit and package tag.

### Changed

- Upgrade the pinned Buzz relay and web assets from `v0.4.26` to `v0.5.0`,
  including use-limited invites, richer search filters, and relay reliability
  improvements.

### Security

- Include upstream `nostr` 0.44.6, which addresses RUSTSEC-2026-0216 in NIP-44
  payload handling.

## [0.1.6] - 2026-07-26

### Changed

- Upgrade the pinned Buzz relay and web assets from `v0.4.25` to `v0.4.26`,
  including upstream community-management and mobile-pairing refinements.

## [0.1.5] - 2026-07-25

### Changed

- Upgrade the pinned Buzz relay and web assets from `v0.4.24` to `v0.4.25`,
  including upstream community-icon controls and client reliability fixes.

## [0.1.4] - 2026-07-24

### Fixed

- Restored Cloudron 9.1 and 9.2 installation and update compatibility by
  temporarily omitting `packageUrl` until Cloudron 10.0.0 is numerically
  available.

## [0.1.3] - 2026-07-24

### Changed

- Upgrade the pinned Buzz relay and web assets from `v0.4.22` to `v0.4.24`,
  including upstream Redis pool sizing and media, channel, and reconnect fixes.

## [0.1.2] - 2026-07-24

### Added

- Cloudron community catalog metadata, publishing runbook, and
  privacy-reviewed 3:1 screenshot hero.

### Changed

- Require Cloudron `9.1.0` for community-package publishing metadata.

## [0.1.1] - 2026-07-22

### Added in 0.1.1

- Managed, SHA-pinned GitHub release validation for explicit `v*` tags.
- Buzz Desktop `v0.4.22` screenshot gallery with privacy review notes.
- Upstream provenance, deployment-admin isolation, public-surface security, and
  private vulnerability-reporting guidance.
- Agent guidance for private-community onboarding using public Nostr identities
  only.

### Changed

- Clarified first-owner setup for self-hosted relays and the public NIP-11,
  readiness, invite, and Git-forge surfaces.
- Added public-source regression checks that reject tracked symlinks and
  absolute user home-directory paths.

### Removed

- Local-only agent command symlink from the published source tree.

## 0.1.0 - 2026-07-22

### Added

- Initial private Cloudron package for Buzz `v0.4.22`.
- Pinned Buzz, MinIO, MinIO client, and Cloudron base image digests.
- Cloudron PostgreSQL, Redis, and local-storage integration.
- Private bundled MinIO object storage for media and Git packfiles.
- Stable relay identity, closed membership, NIP-98 HTTP authentication,
  NIP-OA agent delegation, and authenticated media reads.
- `buzz-ctl` owner and membership administration without private-key disclosure.
- Supervisor lifecycle management, readiness checks, and deployment documentation.
