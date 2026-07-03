use std::path::{Path, PathBuf};

use crate::core::error::AppReopenError;

use windows::core::{PCWSTR, PWSTR};
use windows::Win32::Foundation::{CloseHandle, DuplicateHandle, HANDLE, DUPLICATE_CLOSE_SOURCE, INVALID_HANDLE_VALUE};
use windows::Win32::System::Diagnostics::ToolHelp::{
    CreateToolhelp32Snapshot, Process32FirstW, Process32NextW, PROCESSENTRY32W, TH32CS_SNAPPROCESS,
};
use windows::Win32::System::Threading::{
    CreateProcessW, GetCurrentProcess, OpenProcess, QueryFullProcessImageNameW, PROCESS_CREATION_FLAGS,
    PROCESS_INFORMATION, PROCESS_NAME_WIN32, PROCESS_QUERY_LIMITED_INFORMATION, STARTF_USESHOWWINDOW,
    STARTUPINFOW,
};

pub fn find_pids_by_names(names: &[&str]) -> Vec<u32> {
    let mut result = Vec::new();
    let snapshot = unsafe { CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0) };
    if snapshot.is_err() || snapshot == Ok(INVALID_HANDLE_VALUE) {
        return result;
    }
    let snapshot = snapshot.unwrap();

    let mut entry = PROCESSENTRY32W {
        dwSize: std::mem::size_of::<PROCESSENTRY32W>() as u32,
        ..Default::default()
    };

    let mut ok = unsafe { Process32FirstW(snapshot, &mut entry) };
    while ok.is_ok() {
        let exe = wide_to_string(&entry.szExeFile);
        if names.iter().any(|n| exe.eq_ignore_ascii_case(n)) {
            result.push(entry.th32ProcessID);
        }
        ok = unsafe { Process32NextW(snapshot, &mut entry) };
    }

    let _ = unsafe { CloseHandle(snapshot) };
    result
}

pub fn exe_path_for_pid(pid: u32) -> Option<PathBuf> {
    unsafe {
        let process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, pid).ok()?;
        let mut buffer = vec![0u16; 1024];
        let mut size = buffer.len() as u32;
        let ok = QueryFullProcessImageNameW(
            process,
            PROCESS_NAME_WIN32,
            PWSTR(buffer.as_mut_ptr()),
            &mut size,
        );
        let _ = CloseHandle(process);
        if ok.is_err() {
            return None;
        }
        Some(PathBuf::from(String::from_utf16_lossy(
            &buffer[..size as usize],
        )))
    }
}

pub fn launch_exe(path: &Path) -> Result<u32, AppReopenError> {
    let mut cmd = path
        .to_string_lossy()
        .encode_utf16()
        .chain(std::iter::once(0))
        .collect::<Vec<u16>>();

    let mut si = STARTUPINFOW::default();
    si.cb = std::mem::size_of::<STARTUPINFOW>() as u32;
    si.dwFlags = STARTF_USESHOWWINDOW;
    let mut pi = PROCESS_INFORMATION::default();

    let created = unsafe {
        CreateProcessW(
            PCWSTR(cmd.as_mut_ptr()),
            PWSTR::null(),
            None,
            None,
            false,
            PROCESS_CREATION_FLAGS(0),
            None,
            None,
            &si,
            &mut pi,
        )
    };

    if created.is_err() {
        let code = unsafe { windows::Win32::Foundation::GetLastError().0 };
        return Err(AppReopenError::LaunchFailed(code));
    }

    let pid = pi.dwProcessId;
    unsafe {
        let _ = CloseHandle(pi.hThread);
        let _ = CloseHandle(pi.hProcess);
    }
    Ok(pid)
}

pub fn open_process_for_dup(pid: u32) -> Result<HANDLE, AppReopenError> {
    use windows::Win32::System::Threading::{OpenProcess, PROCESS_DUP_HANDLE, PROCESS_QUERY_INFORMATION};

    unsafe {
        OpenProcess(
            PROCESS_DUP_HANDLE | PROCESS_QUERY_INFORMATION,
            false,
            pid,
        )
    }
    .or_else(|_| unsafe { OpenProcess(PROCESS_DUP_HANDLE, false, pid) })
    .map_err(|_| AppReopenError::AccessDenied)
}

pub fn duplicate_close_source(
    src_process: HANDLE,
    src_handle: HANDLE,
) -> Result<(), AppReopenError> {
    let mut new_handle = HANDLE::default();
    unsafe {
        DuplicateHandle(
            src_process,
            src_handle,
            GetCurrentProcess(),
            &mut new_handle,
            0,
            false,
            DUPLICATE_CLOSE_SOURCE,
        )
        .map_err(|_| AppReopenError::AccessDenied)?;
        let _ = CloseHandle(new_handle);
    }
    Ok(())
}

fn wide_to_string(wide: &[u16]) -> String {
    let end = wide.iter().position(|&c| c == 0).unwrap_or(wide.len());
    String::from_utf16_lossy(&wide[..end])
}
