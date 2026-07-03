use tauri::State;
use uuid::Uuid;

use crate::core::instance;
use crate::core::profile::ProfileStore;
use crate::core::types::{AppInstance, AppProfile, WeChatInstallInfo};
use crate::core::wechat;

#[tauri::command]
pub fn resolve_wechat() -> Result<WeChatInstallInfo, String> {
    wechat::resolve().map_err(|e| e.to_string())
}

#[tauri::command]
pub fn list_profiles(store: State<'_, ProfileStore>) -> Result<Vec<AppProfile>, String> {
    store.list().map_err(|e| e.to_string())
}

#[tauri::command]
pub fn add_wechat_profile(store: State<'_, ProfileStore>) -> Result<AppProfile, String> {
    let info = wechat::resolve().map_err(|e| e.to_string())?;

    let profiles = store.list().map_err(|e| e.to_string())?;
    if profiles.iter().any(|p| p.source_exe == info.exe_path) {
        return Err("微信已在列表中".into());
    }

    let profile = AppProfile {
        id: Uuid::new_v4(),
        name: info.display_name.clone(),
        source_exe: info.exe_path.clone(),
        wechat_version: info.wechat_version,
        instances: Vec::new(),
    };

    store.add(profile.clone()).map_err(|e| e.to_string())?;
    Ok(profile)
}

#[tauri::command]
pub fn create_instance(
    profile_id: String,
    store: State<'_, ProfileStore>,
) -> Result<AppInstance, String> {
    let id = Uuid::parse_str(&profile_id).map_err(|e| e.to_string())?;

    store
        .with_profile_mut(id, |profile| {
            let instance = instance::open_new_instance(profile)?;
            profile.instances.push(instance.clone());
            Ok(instance)
        })
        .map_err(|e| e.to_string())
}
