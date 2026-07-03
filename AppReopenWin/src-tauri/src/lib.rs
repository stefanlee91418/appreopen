mod commands;
mod core;
mod platform;

use tauri::Manager;

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            commands::resolve_wechat,
            commands::list_profiles,
            commands::add_wechat_profile,
            commands::create_instance,
        ])
        .setup(|app| {
            let store = core::profile::ProfileStore::load()
                .unwrap_or_else(|_| core::profile::ProfileStore::empty());
            app.manage(store);
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
