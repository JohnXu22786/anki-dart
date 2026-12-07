# Anki Core runtime host bridge

This crate exports a panic-contained C ABI over `init_backend`,
`Backend::run_service_method`, `Backend::run_db_command_bytes`, and Core's
collection open/close services. The service method payload is the existing
protobuf byte stream. DB commands keep Core's JSON byte contract. Errors from
generated service and DB commands remain Core's encoded `BackendError`; ABI
argument and panic failures have a separate nonzero status.
Service and method IDs are the indexes generated from Core's descriptor set.
Callers can invoke Core's `LatestProgress` and `SetWantsAbort` methods through
the same byte API to poll or abort work where Core exposes them. Native calls
run on worker isolates so synchronous Core work does not block the app isolate.
Pass `allowConcurrent: true` for those progress and abort methods so they can
be dispatched while another backend call is running.

The dependency is the official Anki repository at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. `Cargo.lock` was initialized from
that checkout to keep its compatible Rust dependency versions. The generated
descriptor set is byte-for-byte identical to the descriptor set emitted by
Core's `anki_proto` build for that revision; its SHA-256 and the source hashes
are recorded in `SOURCE.sha256`.

Build and run the real-backend integration check from `apps/anki`:

```sh
cargo test --manifest-path rust/anki_core_bridge/Cargo.toml
cargo build --release --manifest-path rust/anki_core_bridge/Cargo.toml
```

The build requires Rust, Cargo, and `protoc` on `PATH`. Android, iOS, macOS,
Linux, and Windows Flutter packaging must build the corresponding target
library and bundle it using the platform's native linker/asset mechanism. The
Dart adapter resolves `libanki_core_bridge.so` on Android/Linux,
`libanki_core_bridge.dylib` on macOS, `anki_core_bridge.dll` on Windows, and
process symbols on iOS. The repository CI currently builds and executes the
Linux host crate; other platform packaging remains a follow-up.

Web is not supported by this native ABI. The pinned `anki` crate depends on
filesystem-backed `rusqlite`, `dirs`, multi-threaded Tokio, and network/TLS
services. Those APIs need a separate browser host design (virtual filesystem,
web networking, and browser-compatible concurrency) before wasm can preserve
Core collection ownership. The Web Dart factory returns an explicit
`UnsupportedError`; it never substitutes a fake backend. A wasm compile check
is recorded in the task delivery evidence.

The Core crate and its generated protocol sources are distributed under
AGPL-3.0-or-later; the upstream copyright and license header is retained in
the bridge. The full license is available at `../../../../COPYING`.
