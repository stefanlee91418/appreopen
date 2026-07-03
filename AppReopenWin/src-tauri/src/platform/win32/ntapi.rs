//! 枚举进程句柄并查询 Mutant（Mutex）对象名称（手动 FFI）。

use std::ffi::c_void;
use std::mem::size_of;
use std::ptr::null_mut;

use windows::Win32::Foundation::{CloseHandle, DuplicateHandle, HANDLE, DUPLICATE_SAME_ACCESS};
use windows::Win32::System::Threading::GetCurrentProcess;

use crate::core::error::AppReopenError;
use crate::platform::win32::process::{duplicate_close_source, open_process_for_dup};

const STATUS_SUCCESS: i32 = 0;
const STATUS_INFO_LENGTH_MISMATCH: i32 = 0xC0000004u32 as i32;

const SYSTEM_HANDLE_INFORMATION_CLASS: u32 = 16;
const SYSTEM_EXTENDED_HANDLE_INFORMATION_CLASS: u32 = 64;
const OBJECT_NAME_INFORMATION_CLASS: u32 = 1;
const OBJECT_TYPE_INFORMATION_CLASS: u32 = 2;

#[repr(C)]
struct UnicodeString {
    length: u16,
    maximum_length: u16,
    buffer: *mut u16,
}

/// x64 使用 Extended 结构；布局与 Windows SDK 一致。
#[repr(C)]
struct SystemHandleTableEntryInfoEx {
    object: *mut c_void,
    unique_process_id: usize,
    handle_value: usize,
    granted_access: u32,
    creator_back_trace_index: u16,
    object_type_index: u16,
    handle_attributes: u32,
    reserved: u32,
}

#[repr(C)]
struct SystemExtendedHandleInformation {
    number_of_handles: usize,
    reserved: usize,
}

/// 32 位回退结构（无 reserved 字段）。
#[repr(C)]
struct SystemHandleTableEntryInfo {
    unique_process_id: u16,
    creator_back_trace_index: u16,
    object_type_index: u8,
    handle_attributes: u8,
    handle_value: u16,
    object: *mut c_void,
    granted_access: u32,
}

#[link(name = "ntdll")]
extern "system" {
    fn NtQuerySystemInformation(
        system_information_class: u32,
        system_information: *mut c_void,
        system_information_length: u32,
        return_length: *mut u32,
    ) -> i32;

    fn NtQueryObject(
        handle: HANDLE,
        object_information_class: u32,
        object_information: *mut c_void,
        object_information_length: u32,
        return_length: *mut u32,
    ) -> i32;
}

#[derive(Debug, Clone)]
pub struct SystemHandle {
    pub handle_value: usize,
    pub object_type: String,
    pub object_name: String,
}

pub fn list_process_handles(pid: u32) -> Result<Vec<SystemHandle>, AppReopenError> {
    let all = query_all_handles()?;
    let mut out = Vec::new();

    for entry in all {
        if entry.pid != pid {
            continue;
        }
        if let Some(info) = query_handle_info(pid, entry.handle_value) {
            out.push(info);
        }
    }

    Ok(out)
}

pub fn duplicate_close_in_process(pid: u32, handle_value: usize) -> Result<(), AppReopenError> {
    let process = open_process_for_dup(pid)?;
    let src_handle = HANDLE(handle_value as *mut c_void);
    let result = duplicate_close_source(process, src_handle);
    let _ = unsafe { CloseHandle(process) };
    result
}

struct RawHandleEntry {
    pid: u32,
    handle_value: usize,
}

fn query_all_handles() -> Result<Vec<RawHandleEntry>, AppReopenError> {
    #[cfg(target_pointer_width = "64")]
    {
        return query_all_handles_ex();
    }
    #[cfg(not(target_pointer_width = "64"))]
    {
        query_all_handles_legacy()
    }
}

#[cfg(target_pointer_width = "64")]
fn query_all_handles_ex() -> Result<Vec<RawHandleEntry>, AppReopenError> {
    let mut buffer_len = 0x20000usize;
    loop {
        let mut buffer = vec![0u8; buffer_len];
        let mut return_len = 0u32;
        let status = unsafe {
            NtQuerySystemInformation(
                SYSTEM_EXTENDED_HANDLE_INFORMATION_CLASS,
                buffer.as_mut_ptr() as *mut c_void,
                buffer_len as u32,
                &mut return_len,
            )
        };

        if status == STATUS_INFO_LENGTH_MISMATCH {
            buffer_len = buffer_len.saturating_mul(2);
            continue;
        }
        if status != STATUS_SUCCESS {
            return Err(AppReopenError::NtApiFailed(format!(
                "NtQuerySystemInformation(Extended): 0x{status:X}"
            )));
        }

        let header = unsafe { &*(buffer.as_ptr() as *const SystemExtendedHandleInformation) };
        let count = header.number_of_handles;
        let entry_size = size_of::<SystemHandleTableEntryInfoEx>();
        let base = unsafe { buffer.as_ptr().add(size_of::<SystemExtendedHandleInformation>()) };
        let mut entries = Vec::with_capacity(count);

        for i in 0..count {
            let entry =
                unsafe { &*(base.add(i * entry_size) as *const SystemHandleTableEntryInfoEx) };
            entries.push(RawHandleEntry {
                pid: entry.unique_process_id as u32,
                handle_value: entry.handle_value,
            });
        }
        return Ok(entries);
    }
}

#[cfg(not(target_pointer_width = "64"))]
fn query_all_handles_legacy() -> Result<Vec<RawHandleEntry>, AppReopenError> {
    let mut buffer_len = 0x10000usize;
    loop {
        let mut buffer = vec![0u8; buffer_len];
        let mut return_len = 0u32;
        let status = unsafe {
            NtQuerySystemInformation(
                SYSTEM_HANDLE_INFORMATION_CLASS,
                buffer.as_mut_ptr() as *mut c_void,
                buffer_len as u32,
                &mut return_len,
            )
        };

        if status == STATUS_INFO_LENGTH_MISMATCH {
            buffer_len = buffer_len.saturating_mul(2);
            continue;
        }
        if status != STATUS_SUCCESS {
            return Err(AppReopenError::NtApiFailed(format!(
                "NtQuerySystemInformation: 0x{status:X}"
            )));
        }

        let count = unsafe { *(buffer.as_ptr() as *const u32) } as usize;
        let entry_size = size_of::<SystemHandleTableEntryInfo>();
        let base = unsafe { buffer.as_ptr().add(size_of::<u32>()) };
        let mut entries = Vec::with_capacity(count);

        for i in 0..count {
            let entry = unsafe { &*(base.add(i * entry_size) as *const SystemHandleTableEntryInfo) };
            entries.push(RawHandleEntry {
                pid: entry.unique_process_id as u32,
                handle_value: entry.handle_value as usize,
            });
        }
        return Ok(entries);
    }
}

fn query_handle_info(pid: u32, handle_value: usize) -> Option<SystemHandle> {
    let process = open_process_for_dup(pid).ok()?;
    let mut dup = HANDLE::default();

    let dup_ok = unsafe {
        DuplicateHandle(
            process,
            HANDLE(handle_value as *mut c_void),
            GetCurrentProcess(),
            &mut dup,
            0,
            false,
            DUPLICATE_SAME_ACCESS,
        )
    };
    let _ = unsafe { CloseHandle(process) };
    if dup_ok.is_err() {
        return None;
    }

    let object_type = query_object_type(dup).unwrap_or_default();
    let object_name = query_object_name(dup).unwrap_or_default();
    let _ = unsafe { CloseHandle(dup) };

    Some(SystemHandle {
        handle_value,
        object_type,
        object_name,
    })
}

fn query_object_type(handle: HANDLE) -> Option<String> {
    let mut return_len = 0u32;
    let status = unsafe {
        NtQueryObject(
            handle,
            OBJECT_TYPE_INFORMATION_CLASS,
            null_mut(),
            0,
            &mut return_len,
        )
    };
    if status != STATUS_INFO_LENGTH_MISMATCH && status != STATUS_SUCCESS {
        return None;
    }

    let mut buffer = vec![0u8; return_len as usize + 0x200];
    let status = unsafe {
        NtQueryObject(
            handle,
            OBJECT_TYPE_INFORMATION_CLASS,
            buffer.as_mut_ptr() as *mut c_void,
            buffer.len() as u32,
            &mut return_len,
        )
    };
    if status != STATUS_SUCCESS {
        return None;
    }

    let type_name = unsafe { &*(buffer.as_ptr() as *const UnicodeString) };
    unicode_string_to_string(type_name)
}

fn query_object_name(handle: HANDLE) -> Option<String> {
    let mut return_len = 0u32;
    let status = unsafe {
        NtQueryObject(
            handle,
            OBJECT_NAME_INFORMATION_CLASS,
            null_mut(),
            0,
            &mut return_len,
        )
    };
    if status != STATUS_INFO_LENGTH_MISMATCH && status != STATUS_SUCCESS {
        return None;
    }

    let mut buffer = vec![0u8; return_len as usize + 0x200];
    let status = unsafe {
        NtQueryObject(
            handle,
            OBJECT_NAME_INFORMATION_CLASS,
            buffer.as_mut_ptr() as *mut c_void,
            buffer.len() as u32,
            &mut return_len,
        )
    };
    if status != STATUS_SUCCESS {
        return None;
    }

    let name = unsafe { &*(buffer.as_ptr() as *const UnicodeString) };
    unicode_string_to_string(name)
}

fn unicode_string_to_string(us: &UnicodeString) -> Option<String> {
    if us.buffer.is_null() || us.length == 0 {
        return Some(String::new());
    }
    let len = (us.length / 2) as usize;
    let slice = unsafe { std::slice::from_raw_parts(us.buffer, len) };
    Some(String::from_utf16_lossy(slice))
}
