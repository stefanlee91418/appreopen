use std::fs;
use std::path::PathBuf;
use std::sync::Mutex;

use uuid::Uuid;

use crate::core::error::AppReopenError;
use crate::core::types::AppProfile;

pub struct ProfileStore {
    inner: Mutex<StoreInner>,
}

struct StoreInner {
    path: PathBuf,
    profiles: Vec<AppProfile>,
}

impl ProfileStore {
    pub fn empty() -> Self {
        let path = config_path().unwrap_or_else(|_| {
            dirs::data_dir()
                .unwrap_or_else(|| PathBuf::from("."))
                .join("AppReopen")
                .join("profiles.json")
        });
        Self {
            inner: Mutex::new(StoreInner {
                path,
                profiles: Vec::new(),
            }),
        }
    }

    pub fn load() -> Result<Self, AppReopenError> {
        let path = config_path()?;
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent)
                .map_err(|e| AppReopenError::Config(e.to_string()))?;
        }

        let profiles = if path.is_file() {
            let data = fs::read_to_string(&path)
                .map_err(|e| AppReopenError::Config(e.to_string()))?;
            serde_json::from_str(&data)
                .map_err(|e| AppReopenError::Config(e.to_string()))?
        } else {
            Vec::new()
        };

        Ok(Self {
            inner: Mutex::new(StoreInner { path, profiles }),
        })
    }

    pub fn list(&self) -> Result<Vec<AppProfile>, AppReopenError> {
        Ok(self.inner.lock().unwrap().profiles.clone())
    }

    pub fn add(&self, profile: AppProfile) -> Result<(), AppReopenError> {
        let mut guard = self.inner.lock().unwrap();
        guard.profiles.push(profile);
        Self::save_locked(&guard)
    }

    pub fn with_profile_mut<R>(
        &self,
        profile_id: Uuid,
        f: impl FnOnce(&mut AppProfile) -> Result<R, AppReopenError>,
    ) -> Result<R, AppReopenError> {
        let mut guard = self.inner.lock().unwrap();
        let profile = guard
            .profiles
            .iter_mut()
            .find(|p| p.id == profile_id)
            .ok_or_else(|| AppReopenError::Config("找不到应用配置".into()))?;
        let result = f(profile)?;
        Self::save_locked(&guard)?;
        Ok(result)
    }

    fn save_locked(guard: &StoreInner) -> Result<(), AppReopenError> {
        let data = serde_json::to_string_pretty(&guard.profiles)
            .map_err(|e| AppReopenError::Config(e.to_string()))?;
        fs::write(&guard.path, data).map_err(|e| AppReopenError::Config(e.to_string()))
    }
}

fn config_path() -> Result<PathBuf, AppReopenError> {
    let base = dirs::data_dir().ok_or_else(|| AppReopenError::Config("无法定位 AppData".into()))?;
    Ok(base.join("AppReopen").join("profiles.json"))
}
