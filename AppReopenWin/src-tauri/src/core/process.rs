use std::path::Path;
use std::time::Duration;
use std::thread;

use crate::core::error::AppReopenError;

#[cfg(windows)]
use crate::platform::win32::process as win_process;

/// 枚举匹配名称的进程 PID。
pub fn find_pids(process_names: &[&str]) -> Vec<u32> {
    #[cfg(windows)]
    {
        win_process::find_pids_by_names(process_names)
    }
    #[cfg(not(windows))]
    {
        let _ = process_names;
        Vec::new()
    }
}

/// 启动可执行文件，返回新进程 PID。
pub fn launch(exe_path: &Path) -> Result<u32, AppReopenError> {
    #[cfg(windows)]
    {
        win_process::launch_exe(exe_path)
    }
    #[cfg(not(windows))]
    {
        let _ = exe_path;
        Err(AppReopenError::UnsupportedPlatform)
    }
}

/// 启动后短暂等待，给微信时间创建 Mutex。
pub fn launch_with_warmup(exe_path: &Path) -> Result<u32, AppReopenError> {
    let pid = launch(exe_path)?;
    thread::sleep(Duration::from_millis(300));
    Ok(pid)
}
