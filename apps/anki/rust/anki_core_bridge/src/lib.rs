// Copyright: Ankitects Pty Ltd and contributors
// License: GNU AGPL, version 3 or later; http://www.gnu.org/licenses/agpl.html

//! Small C ABI around the pinned Anki Core backend. All protobuf and JSON
//! payloads remain opaque bytes here, preserving Core's wire contracts.

use std::panic::{catch_unwind, AssertUnwindSafe};
use std::ptr;
use std::slice;

use anki::backend::{init_backend, Backend};
use anki::services::BackendCollectionService;
use anki_proto::collection::{CloseCollectionRequest, OpenCollectionRequest};

pub struct CoreHandle {
    backend: Backend,
}

/// Every returned byte buffer is owned by this library and must be released
/// with `anki_core_bytes_free`. An empty buffer is represented by null/0.
unsafe fn put_bytes(bytes: Vec<u8>, out_ptr: *mut *mut u8, out_len: *mut usize) {
    if bytes.is_empty() {
        *out_ptr = ptr::null_mut();
        *out_len = 0;
    } else {
        let boxed = bytes.into_boxed_slice();
        *out_len = boxed.len();
        *out_ptr = Box::into_raw(boxed) as *mut u8;
    }
}

/// # Safety
/// Non-empty input must point to `len` readable bytes. Output pointers must be
/// writable and non-null. Returned buffers belong to the caller until freed.
#[no_mangle]
pub unsafe extern "C" fn anki_core_backend_create(
    input: *const u8,
    len: usize,
    out_backend: *mut *mut CoreHandle,
    out_error: *mut *mut u8,
    out_error_len: *mut usize,
) -> i32 {
    if out_backend.is_null() || out_error.is_null() || out_error_len.is_null() {
        return 1;
    }
    *out_backend = ptr::null_mut();
    *out_error = ptr::null_mut();
    *out_error_len = 0;
    let result = catch_unwind(AssertUnwindSafe(|| {
        let input = bytes_from_raw(input, len)?;
        init_backend(input).map_err(|err| err.into_bytes())
    }));
    match result {
        Ok(Ok(backend)) => {
            *out_backend = Box::into_raw(Box::new(CoreHandle { backend }));
            0
        }
        Ok(Err(error)) => {
            put_bytes(error, out_error, out_error_len);
            2
        }
        Err(_) => {
            put_bytes(
                b"Anki Core panicked while creating the backend".to_vec(),
                out_error,
                out_error_len,
            );
            3
        }
    }
}

/// Run one of Core's generated protobuf service methods.
///
/// # Safety
/// `backend` must be a live handle. Input and output pointers follow the
/// ownership contract documented above.
#[no_mangle]
pub unsafe extern "C" fn anki_core_run_service_method(
    backend: *mut CoreHandle,
    service: u32,
    method: u32,
    input: *const u8,
    len: usize,
    out_bytes: *mut *mut u8,
    out_len: *mut usize,
) -> i32 {
    run_backend_call(backend, input, len, out_bytes, out_len, |backend, bytes| {
        backend.run_service_method(service, method, bytes)
    })
}

/// Run a Core DB command. Input and output are Core's existing JSON format.
///
/// # Safety
/// `backend` must be a live handle. Input and output pointers follow the
/// ownership contract documented above.
#[no_mangle]
pub unsafe extern "C" fn anki_core_run_db_command(
    backend: *mut CoreHandle,
    input: *const u8,
    len: usize,
    out_bytes: *mut *mut u8,
    out_len: *mut usize,
) -> i32 {
    run_backend_call(backend, input, len, out_bytes, out_len, |backend, bytes| {
        backend.run_db_command_bytes(bytes)
    })
}

/// Open a collection using Core's collection builder and the host's profile
/// paths. Paths are UTF-8 bytes and remain owned by the caller.
#[no_mangle]
pub unsafe extern "C" fn anki_core_backend_open_collection(
    handle: *mut CoreHandle,
    collection_path: *const u8,
    collection_path_len: usize,
    media_folder_path: *const u8,
    media_folder_path_len: usize,
    media_db_path: *const u8,
    media_db_path_len: usize,
    out_error: *mut *mut u8,
    out_error_len: *mut usize,
) -> i32 {
    run_collection_call(handle, out_error, out_error_len, || {
        let collection_path = path_from_raw(collection_path, collection_path_len)?;
        let media_folder_path = path_from_raw(media_folder_path, media_folder_path_len)?;
        let media_db_path = path_from_raw(media_db_path, media_db_path_len)?;
        (*handle)
            .backend
            .open_collection(OpenCollectionRequest {
                collection_path,
                media_folder_path,
                media_db_path,
            })
            .map_err(|err| err.to_string().into_bytes())
    })
}

/// Close the active collection using Core's close path.
#[no_mangle]
pub unsafe extern "C" fn anki_core_backend_close_collection(
    handle: *mut CoreHandle,
    out_error: *mut *mut u8,
    out_error_len: *mut usize,
) -> i32 {
    run_collection_call(handle, out_error, out_error_len, || {
        (*handle)
            .backend
            .close_collection(CloseCollectionRequest::default())
            .map_err(|err| err.to_string().into_bytes())
    })
}

unsafe fn run_collection_call(
    handle: *mut CoreHandle,
    out_error: *mut *mut u8,
    out_error_len: *mut usize,
    call: impl FnOnce() -> Result<(), Vec<u8>>,
) -> i32 {
    if handle.is_null() || out_error.is_null() || out_error_len.is_null() {
        return 1;
    }
    *out_error = ptr::null_mut();
    *out_error_len = 0;
    match catch_unwind(AssertUnwindSafe(call)) {
        Ok(Ok(())) => 0,
        Ok(Err(error)) => {
            put_bytes(error, out_error, out_error_len);
            2
        }
        Err(_) => {
            put_bytes(
                b"Anki Core panicked while changing collection state".to_vec(),
                out_error,
                out_error_len,
            );
            3
        }
    }
}

unsafe fn path_from_raw(input: *const u8, len: usize) -> Result<String, Vec<u8>> {
    let bytes = bytes_from_raw(input, len)?;
    std::str::from_utf8(bytes)
        .map(str::to_owned)
        .map_err(|_| b"collection paths must be valid UTF-8".to_vec())
}

unsafe fn run_backend_call(
    handle: *mut CoreHandle,
    input: *const u8,
    len: usize,
    out_bytes: *mut *mut u8,
    out_len: *mut usize,
    call: impl FnOnce(&Backend, &[u8]) -> Result<Vec<u8>, Vec<u8>>,
) -> i32 {
    if handle.is_null() || out_bytes.is_null() || out_len.is_null() {
        return 1;
    }
    *out_bytes = ptr::null_mut();
    *out_len = 0;
    let result = catch_unwind(AssertUnwindSafe(|| {
        let bytes = bytes_from_raw(input, len)?;
        Ok::<_, Vec<u8>>(call(&(*handle).backend, bytes))
    }));
    match result {
        Ok(Ok(Ok(bytes))) => {
            put_bytes(bytes, out_bytes, out_len);
            0
        }
        Ok(Ok(Err(error))) => {
            put_bytes(error, out_bytes, out_len);
            2
        }
        Ok(Err(error)) => {
            put_bytes(error, out_bytes, out_len);
            1
        }
        Err(_) => {
            put_bytes(
                b"Anki Core panicked while running a command".to_vec(),
                out_bytes,
                out_len,
            );
            3
        }
    }
}

unsafe fn bytes_from_raw<'a>(input: *const u8, len: usize) -> Result<&'a [u8], Vec<u8>> {
    if len == 0 {
        Ok(&[])
    } else if input.is_null() {
        Err(b"null input with non-zero length".to_vec())
    } else {
        Ok(slice::from_raw_parts(input, len))
    }
}

/// Release a buffer returned by any bridge call.
///
/// # Safety
/// `bytes` must be a pointer returned by this library, with the matching len.
#[no_mangle]
pub unsafe extern "C" fn anki_core_bytes_free(bytes: *mut u8, len: usize) {
    if !bytes.is_null() {
        drop(Box::from_raw(ptr::slice_from_raw_parts_mut(bytes, len)));
    }
}

/// Close the backend and release its collection, runtime, and worker state.
///
/// # Safety
/// `backend` must be a live handle returned by `anki_core_backend_create` and
/// must not be used again after this call.
#[no_mangle]
pub unsafe extern "C" fn anki_core_backend_drop(backend: *mut CoreHandle) {
    if !backend.is_null() {
        let _ = catch_unwind(AssertUnwindSafe(|| {
            let handle = Box::from_raw(backend);
            // Core owns collection shutdown and any associated background
            // task joins; dropping the opaque handle is the final fallback.
            let _ = handle
                .backend
                .close_collection(CloseCollectionRequest::default());
            drop(handle);
        }));
    }
}

#[cfg(test)]
mod backend_integration;
