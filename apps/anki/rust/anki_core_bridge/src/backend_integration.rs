// Copyright: Ankitects Pty Ltd and contributors
// License: GNU AGPL, version 3 or later; http://www.gnu.org/licenses/agpl.html

use std::fs;
use std::path::PathBuf;
use std::time::{SystemTime, UNIX_EPOCH};

use anki_proto::collection::OpenCollectionRequest;
use prost::Message;
use prost_reflect::DescriptorPool;

use crate::{
    anki_core_backend_create, anki_core_backend_drop, anki_core_backend_open_collection,
    anki_core_bytes_free, anki_core_run_db_command, anki_core_run_service_method, CoreHandle,
};

struct CollectionDir(PathBuf);

impl CollectionDir {
    fn new() -> Self {
        let stamp = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let path = std::env::temp_dir().join(format!("anki-core-bridge-{stamp}"));
        fs::create_dir_all(&path).unwrap();
        Self(path)
    }

    fn request(&self, name: &str) -> OpenCollectionRequest {
        let profile = self.0.join(name);
        fs::create_dir_all(profile.join("media")).unwrap();
        OpenCollectionRequest {
            collection_path: profile.join("collection.anki2").to_string_lossy().into(),
            media_folder_path: profile.join("media").to_string_lossy().into(),
            media_db_path: profile.join("media.db").to_string_lossy().into(),
        }
    }
}

impl Drop for CollectionDir {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

unsafe fn create_backend() -> *mut CoreHandle {
    let init = anki_proto::backend::BackendInit::default().encode_to_vec();
    let mut backend = std::ptr::null_mut();
    let mut error = std::ptr::null_mut();
    let mut error_len = 0;
    let status = anki_core_backend_create(
        init.as_ptr(),
        init.len(),
        &mut backend,
        &mut error,
        &mut error_len,
    );
    if error_len != 0 {
        anki_core_bytes_free(error, error_len);
    }
    assert_eq!(status, 0);
    backend
}

unsafe fn db(backend: *mut CoreHandle, command: &[u8]) -> (i32, Vec<u8>) {
    let mut output = std::ptr::null_mut();
    let mut length = 0;
    let status = anki_core_run_db_command(
        backend,
        command.as_ptr(),
        command.len(),
        &mut output,
        &mut length,
    );
    let bytes = if length == 0 {
        Vec::new()
    } else {
        std::slice::from_raw_parts(output, length).to_vec()
    };
    if !output.is_null() {
        anki_core_bytes_free(output, length);
    }
    (status, bytes)
}

unsafe fn service(
    backend: *mut CoreHandle,
    service_id: u32,
    method_id: u32,
    request: &[u8],
) -> (i32, Vec<u8>) {
    let mut output = std::ptr::null_mut();
    let mut length = 0;
    let status = anki_core_run_service_method(
        backend,
        service_id,
        method_id,
        request.as_ptr(),
        request.len(),
        &mut output,
        &mut length,
    );
    let bytes = if length == 0 {
        Vec::new()
    } else {
        std::slice::from_raw_parts(output, length).to_vec()
    };
    if !output.is_null() {
        anki_core_bytes_free(output, length);
    }
    (status, bytes)
}

fn service_method_ids(service_name: &str, method_name: &str) -> (u32, u32) {
    let descriptors = DescriptorPool::decode(include_bytes!("../anki_descriptors.bin").as_ref())
        .expect("pinned Core descriptor set decodes");
    let service = descriptors
        .get_service_by_name(service_name)
        .expect("Core service exists");
    let method = service
        .methods()
        .find(|method| method.name() == method_name)
        .expect("Core method exists");
    (
        service.index().try_into().unwrap(),
        method.index().try_into().unwrap(),
    )
}

unsafe fn open(backend: *mut CoreHandle, request: OpenCollectionRequest) {
    let collection = request.collection_path.into_bytes();
    let media = request.media_folder_path.into_bytes();
    let media_db = request.media_db_path.into_bytes();
    let mut error = std::ptr::null_mut();
    let mut error_len = 0;
    let status = anki_core_backend_open_collection(
        backend,
        collection.as_ptr(),
        collection.len(),
        media.as_ptr(),
        media.len(),
        media_db.as_ptr(),
        media_db.len(),
        &mut error,
        &mut error_len,
    );
    let message = if error_len > 0 {
        String::from_utf8_lossy(std::slice::from_raw_parts(error, error_len)).into_owned()
    } else {
        String::new()
    };
    if !error.is_null() {
        anki_core_bytes_free(error, error_len);
    }
    assert_eq!(status, 0, "{message}");
}

#[test]
fn real_core_backend_opens_profiles_runs_transactions_and_keeps_handles_isolated() {
    let dirs = CollectionDir::new();
    unsafe {
        let first = create_backend();
        let second = create_backend();
        open(first, dirs.request("first"));
        open(second, dirs.request("second"));

        let (status, rows) = db(first, br#"{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}"#);
        assert_eq!(status, 0, "{rows:?}");
        let before: serde_json::Value = serde_json::from_slice(&rows).unwrap();

        assert_eq!(db(first, br#"{"kind":"begin"}"#).0, 0);
        let (status, error) = db(first, br#"{"kind":"executemany","sql":"insert into tags (tag, usn, collapsed) values (?, ?, ?)","args":[["core-bridge-transaction",-1,0]]}"#);
        assert_eq!(status, 0, "{error:?}");
        assert_eq!(db(first, br#"{"kind":"rollback"}"#).0, 0);

        let (status, after_rows) = db(first, br#"{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}"#);
        assert_eq!(status, 0, "{after_rows:?}");
        let after: serde_json::Value = serde_json::from_slice(&after_rows).unwrap();
        assert_eq!(
            before, after,
            "rollback restores the collection transaction"
        );

        assert_eq!(db(first, br#"{"kind":"begin"}"#).0, 0);
        let (status, error) = db(first, br#"{"kind":"executemany","sql":"insert into tags (tag, usn, collapsed) values (?, ?, ?)","args":[["core-bridge-isolation",-1,0]]}"#);
        assert_eq!(status, 0, "{error:?}");
        assert_eq!(db(first, br#"{"kind":"commit"}"#).0, 0);

        let (status, committed_rows) = db(first, br#"{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}"#);
        assert_eq!(status, 0, "{committed_rows:?}");
        let committed: serde_json::Value = serde_json::from_slice(&committed_rows).unwrap();
        assert_eq!(
            before[0][0].as_i64().unwrap() + 1,
            committed[0][0].as_i64().unwrap(),
            "the first profile keeps its committed collection change"
        );

        let (status, malformed_error) = db(first, b"{");
        assert_eq!(status, 2);
        assert!(!malformed_error.is_empty(), "Core error bytes are retained");

        let (status, other_profile_rows) = db(second, br#"{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}"#);
        assert_eq!(status, 0, "{other_profile_rows:?}");
        let other_profile: serde_json::Value = serde_json::from_slice(&other_profile_rows).unwrap();
        assert_eq!(
            before, other_profile,
            "the second profile does not see the first profile's committed change"
        );

        let (progress_service, progress_method) =
            service_method_ids("anki.collection.BackendCollectionService", "LatestProgress");
        assert_eq!(service(first, progress_service, progress_method, &[]).0, 0);
        let (abort_service, abort_method) =
            service_method_ids("anki.collection.BackendCollectionService", "SetWantsAbort");
        assert_eq!(service(first, abort_service, abort_method, &[]).0, 0);

        anki_core_backend_drop(first);
        anki_core_backend_drop(second);
    }
}

#[test]
fn init_rejects_malformed_protobuf_without_unwinding_across_ffi() {
    unsafe {
        let mut backend = std::ptr::null_mut();
        let mut error = std::ptr::null_mut();
        let mut error_len = 0;
        let malformed = [0xff];
        let status = anki_core_backend_create(
            malformed.as_ptr(),
            malformed.len(),
            &mut backend,
            &mut error,
            &mut error_len,
        );
        assert_eq!(status, 2);
        assert!(backend.is_null());
        assert!(error_len > 0);
        anki_core_bytes_free(error, error_len);
    }
}
