use chrono::Utc;
use uuid::Uuid;

use crate::core::error::AppReopenError;
use crate::core::mutex;
use crate::core::process;
use crate::core::types::{AppInstance, AppProfile};

/// 编排多开：首个实例直接启动；后续先关 Mutex 再启动。
pub fn open_new_instance(profile: &AppProfile) -> Result<AppInstance, AppReopenError> {
    let proc_names = profile.wechat_version.process_names();
    let existing = process::find_pids(proc_names);

    if !existing.is_empty() {
        // 微信 4.x 可能有多个 Weixin.exe 进程，需全部扫描并关闭 Mutex
        mutex::close_wechat_mutexes(&existing)?;
    }

    let slot_index = next_slot_index(profile);
    let pid = process::launch_with_warmup(std::path::Path::new(&profile.source_exe))?;

    Ok(AppInstance {
        id: Uuid::new_v4(),
        display_name: format!("{} {}", profile.name, slot_index),
        slot_index,
        last_pid: Some(pid),
        created_at: Utc::now(),
    })
}

fn next_slot_index(profile: &AppProfile) -> u32 {
    profile
        .instances
        .iter()
        .map(|i| i.slot_index)
        .max()
        .unwrap_or(0)
        + 1
}
