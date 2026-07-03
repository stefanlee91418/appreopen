use crate::core::error::AppReopenError;

#[cfg(windows)]
use crate::platform::win32::ntapi::{duplicate_close_in_process, list_process_handles, SystemHandle};

/// 微信各版本可能使用的单实例 Mutex 名称片段。
const MUTEX_NAME_MARKERS: &[&str] = &[
    "XWeChat_App_Instance_Identity_Mutex_Name",
    "_WeChat_App_Instance_Identity_Mutex_Name",
    "_Weixin_App_Instance_Identity_Mutex_Name",
    "App_Instance_Identity_Mutex",
];

/// 关闭所有微信进程中匹配的单实例 Mutex 句柄。
#[cfg(windows)]
pub fn close_wechat_mutexes(pids: &[u32]) -> Result<u32, AppReopenError> {
    let _ = crate::platform::win32::privilege::enable_debug_privilege();

    let mut closed = 0u32;
    for &pid in pids {
        closed += close_wechat_mutex_in_process(pid)?;
    }

    if closed == 0 {
        return Err(AppReopenError::MutexNotFound);
    }

    Ok(closed)
}

#[cfg(windows)]
fn close_wechat_mutex_in_process(pid: u32) -> Result<u32, AppReopenError> {
    let handles = match list_process_handles(pid) {
        Ok(h) => h,
        Err(_) => return Ok(0),
    };

    let mut closed = 0u32;
    for handle in handles {
        if !is_wechat_mutex(&handle) {
            continue;
        }
        if duplicate_close_in_process(pid, handle.handle_value).is_ok() {
            closed += 1;
        }
    }

    Ok(closed)
}

#[cfg(windows)]
fn is_wechat_mutex(handle: &SystemHandle) -> bool {
    let name = handle.object_name.to_ascii_lowercase();
    if name.is_empty() {
        return false;
    }

    let name_matches = MUTEX_NAME_MARKERS
        .iter()
        .any(|marker| name.contains(&marker.to_ascii_lowercase()));

    if !name_matches {
        return false;
    }

    // 优先 Mutant；若类型查询失败但名称命中，仍尝试关闭
    handle.object_type.is_empty()
        || handle.object_type.eq_ignore_ascii_case("Mutant")
        || handle.object_type.eq_ignore_ascii_case("Mutex")
}

#[cfg(windows)]
pub fn close_wechat_mutex(pid: u32, _mutex_names: &[&str]) -> Result<u32, AppReopenError> {
    close_wechat_mutexes(&[pid])
}

#[cfg(not(windows))]
pub fn close_wechat_mutex(_pid: u32, _mutex_names: &[&str]) -> Result<u32, AppReopenError> {
    Err(AppReopenError::UnsupportedPlatform)
}

#[cfg(not(windows))]
pub fn close_wechat_mutexes(_pids: &[u32]) -> Result<u32, AppReopenError> {
    Err(AppReopenError::UnsupportedPlatform)
}
