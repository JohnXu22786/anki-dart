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

The Linux and Windows Flutter builds compile the host library and install it
with the app bundle. macOS builds the host library and copies it into
`Contents/Frameworks`; Android uses `cargo-ndk` to build and package the Rust
library for arm64-v8a, armeabi-v7a, and x86_64. iOS builds a target-specific
static library and force-links its exported C ABI symbols into the Runner
process. The Dart adapter loads the bundled library on each target. These
desktop and mobile runner builds require Rust/Cargo and `protoc`; Android also
requires `cargo-ndk` and the Android NDK. iOS requires the corresponding Rust
Apple target installed. CI verifies the packaged Android library by loading it
in an emulator, runs the real FFI integration test against the macOS and Windows
bundles, and checks that the iOS app binary exports the bridge ABI.

Android and Linux use `libanki_core_bridge.so`, macOS uses
`libanki_core_bridge.dylib`, Windows uses `anki_core_bridge.dll`, and iOS
resolves the statically linked exports through process symbols. The Dart Core
collection runtime is enabled on all these native targets. Web remains
unsupported.

The current bridge exposes only the service methods on Core's `Backend` type;
`CollectionService` operations such as `Undo` are not exposed by that API. App
undo flows must remain unavailable until an existing supported Core service
provides the needed operation.

Web is not supported by this native ABI. The pinned `anki` crate depends on
filesystem-backed `rusqlite`, `dirs`, multi-threaded Tokio, and network/TLS
services. `cargo check --locked --manifest-path rust/anki_core_bridge/Cargo.toml
--target wasm32-unknown-unknown` currently fails in the pinned dependency graph:
`getrandom 0.3.3` emits a compile error because this target has no configured
WebAssembly JavaScript backend. Enabling that backend alone is insufficient;
the filesystem, path discovery, networking, and concurrency APIs also need a
browser host design before wasm can preserve Core collection ownership. The
Web Dart factory returns an explicit `UnsupportedError`; it never substitutes
a fake backend.

The Core crate and its generated protocol sources are distributed under
AGPL-3.0-or-later; the upstream copyright and license header is retained in
the bridge. The full license is available at `../../../../COPYING`.
