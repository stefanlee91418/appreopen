use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum WeChatVersion {
    V3,
    V4,
}

impl WeChatVersion {
    pub fn mutex_names(self) -> &'static [&'static str] {
        match self {
            Self::V3 => &["_WeChat_App_Instance_Identity_Mutex_Name"],
            Self::V4 => &[
                "XWeChat_App_Instance_Identity_Mutex_Name",
                "_Weixin_App_Instance_Identity_Mutex_Name",
                "App_Instance_Identity_Mutex",
            ],
        }
    }

    pub fn process_names(self) -> &'static [&'static str] {
        match self {
            Self::V3 => &["WeChat.exe"],
            Self::V4 => &["Weixin.exe", "XWeChat.exe", "WeChat.exe"],
        }
    }

    pub fn label(self) -> &'static str {
        match self {
            Self::V3 => "微信 3.x",
            Self::V4 => "微信 4.x",
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AppInstance {
    pub id: Uuid,
    pub display_name: String,
    pub slot_index: u32,
    pub last_pid: Option<u32>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AppProfile {
    pub id: Uuid,
    pub name: String,
    pub source_exe: String,
    pub wechat_version: WeChatVersion,
    pub instances: Vec<AppInstance>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WeChatInstallInfo {
    pub exe_path: String,
    pub display_name: String,
    pub version: String,
    pub wechat_version: WeChatVersion,
}
