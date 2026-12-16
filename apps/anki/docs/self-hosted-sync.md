# Self-hosted transfers

AnkiWeb's terms, under [Access to the Service](https://ankiweb.net/account/terms),
allow browser access and synchronization by the approved Anki, AnkiMobile,
AnkiDroid, and AnkiUniversal clients. The terms do not currently allow browser
extensions or other third-party clients. This app is not one of those approved
clients; GPL licensing, protocol compatibility, and using the upstream Core
library do not grant authorization. This app has no AnkiWeb authorization.
Never enter AnkiWeb credentials here. The upstream [Core clarification](https://forums.ankiweb.net/t/74944)
also explains that using Core does not authorize third-party access.

## Native Core

AnkiConnect is an add-on API for accessing a local Anki Desktop instance. It
does not provide AnkiWeb synchronization or authorize this app
to connect to AnkiWeb.

Run a private [Anki sync server](https://docs.ankiweb.net/sync-server.html).
This server is self-hosted and configured explicitly. It is not AnkiWeb. The
official documentation describes desktop-bundled, Python, and Rust server
options and warns that client/server protocol versions need to stay compatible.
This app's native Core client can target a configured server. Web cannot use
the native Core sync transport; its optional same-origin snapshot bridge below
is a separate full-snapshot transfer and is not compatible with Anki sync.
In the deck picker open Sync account, enter the HTTPS server base URL and that
server's credentials. Plain HTTP is limited to loopback. Redirects are rejected.
Opening the dialog loads a saved session locally. Only Sign in or Sync contacts the server. Choose Forget
account before switching servers. Only the token and endpoint are stored using
platform secure storage. Passwords are not saved. If secure storage is unavailable,
the session ends when the dialog closes.

Start sync explicitly. A full download replaces local cards. A full upload
replaces server cards. The app requires confirmation and a local Core backup
before full transfer. This backup excludes media and cannot recover a remote
copy. Back up the server separately. An ambiguous full-sync result stops
without choosing a destructive direction. After any partial transfer, check
media status and the server before repeating it.

To exercise two temporary profiles without a real account, make the pinned
native bridge and the Python anki.syncserver module available and run
`ANKI_LOCAL_SYNC_TEST=1 flutter test test/self_hosted_sync_test.dart`.
The test creates disposable loopback credentials.

## Optional browser snapshot bridge

This is a separate manual full-snapshot protocol for browsers. It cannot merge
edits or connect to an Anki sync server. It is off by default. The app keeps
using IndexedDB when the service is offline. Each bridge serves **one trusted
user and one collection**. Use independent origins, tokens and private data
directories for separate collections. Do not expose the directory as static files.

From apps/anki, build with
`flutter build web --no-web-resources-cdn --dart-define=ANKI_SNAPSHOT_BRIDGE=true`.
Set ANKI_BRIDGE_DIR to an absolute private directory outside the web root.
Supply ANKI_BRIDGE_TOKEN as a random secret of 32–128 URL-safe characters
through the environment. Run `dart tool/snapshot_bridge.dart` as an unprivileged
user. Run just one process per directory. It binds to 127.0.0.1 on port 8734
unless ANKI_BRIDGE_PORT is set. Use an HTTPS reverse proxy on the **same origin**
as the app to route only /anki-snapshot/v1 to the loopback service. Forward
Authorization, If-Match, If-None-Match, ETag and Content-Length. Disable
compression, redirects, caching and request body or authorization logging on
that route. Allow GET, HEAD and PUT with up to 128 MiB per transfer.

In Preferences → Browser-local collection snapshots, choose Upload snapshot or
Download snapshot. Supply the bridge token for this operation and confirm.
There is no background transfer. Upload replaces the current remote revision
only if the version observed before confirmation still matches. On conflict,
stop and compare copies. Download saves a local .ankibackup with media before
switching to the downloaded collection. The bridge retains previous unencrypted
.ankibackup files by SHA-256. Protect these files and monitor free space.
To recover a prior revision, import the corresponding file manually.

### Optional smaller uploads

The bridge advertises `Anki-Snapshot-Delta: adl1` on authenticated HEAD
and GET. Forward that header and the PUT Content-Type unchanged. Older servers
continue to receive complete snapshots. Downloads always transfer the complete
backup. A live browser runtime can retain one verified snapshot in memory
(up to 128 MiB) for its last bridge profile. Closing the page loses this cache.

When the token and strong ETag match, the client can send a smaller PUT with
`application/vnd.anki.snapshot-delta-v1`. ADL1 contains four ASCII magic bytes,
then three big-endian uint32 lengths for the base, retained prefix and retained
suffix, followed by the replacement middle bytes. The single writer verifies
the base hash, reconstructs the entire backup, checks it and publishes a new
revision. Unchanged media at the end can reduce transfer size. This still
replaces a whole snapshot and cannot merge edits. After a disconnect or
conflict, compare revisions before confirming another transfer. There is
no automatic retry or offline upload queue.
