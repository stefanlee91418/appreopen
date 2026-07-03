use std::path::{Path, PathBuf};

use crate::core::error::AppReopenError;
use crate::core::types::{WeChatInstallInfo, WeChatVersion};

#[cfg(windows)]
use crate::platform::win32::registry;
#[cfg(windows)]
use crate::platform::win32::process;
#[cfg(windows)]
use windows::Win32::System::Registry::{HKEY, HKEY_CURRENT_USER, HKEY_LOCAL_MACHINE};

struct RegistryCandidate {
    root: HKEY,
    sub_key: &'static str,
    value: &'static str,
}

const REGISTRY_CANDIDATES: &[RegistryCandidate] = &[
    RegistryCandidate {
        root: HKEY_CURRENT_USER,
        sub_key: r"Software\Tencent\Weixin",
        value: "InstallPath",
    },
    RegistryCandidate {
        root: HKEY_CURRENT_USER,
        sub_key: r"Software\Tencent\WeChat",
        value: "InstallPath",
    },
    RegistryCandidate {
        root: HKEY_CURRENT_USER,
        sub_key: r"Software\Tencent\XWeChat",
        value: "InstallPath",
    },
    RegistryCandidate {
        root: HKEY_CURRENT_USER,
        sub_key: r"Software\Tencent\bugReport\WechatWindows",
        value: "InstallDir",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\Tencent\Weixin",
        value: "InstallPath",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\Tencent\WeChat",
        value: "InstallPath",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\WOW6432Node\Tencent\Weixin",
        value: "InstallPath",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\WOW6432Node\Tencent\WeChat",
        value: "InstallPath",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\Microsoft\Windows\CurrentVersion\Uninstall\Weixin",
        value: "InstallLocation",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Weixin",
        value: "InstallLocation",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\Microsoft\Windows\CurrentVersion\Uninstall\Weixin",
        value: "DisplayIcon",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Weixin",
        value: "DisplayIcon",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\Microsoft\Windows\CurrentVersion\Uninstall\WeChat",
        value: "InstallLocation",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\WeChat",
        value: "InstallLocation",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\Microsoft\Windows\CurrentVersion\Uninstall\WeChat",
        value: "DisplayIcon",
    },
    RegistryCandidate {
        root: HKEY_LOCAL_MACHINE,
        sub_key: r"Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\WeChat",
        value: "DisplayIcon",
    },
];

const EXE_NAMES_V4: &[&str] = &["Weixin.exe", "XWeChat.exe"];
const EXE_NAMES_V3: &[&str] = &["WeChat.exe"];

const COMMON_DIRS: &[&str] = &[
    r"C:\Program Files\Tencent\Weixin",
    r"C:\Program Files (x86)\Tencent\Weixin",
    r"D:\Program Files\Tencent\Weixin",
    r"D:\Program Files (x86)\Tencent\Weixin",
    r"C:\Program Files\Tencent\WeChat",
    r"C:\Program Files (x86)\Tencent\WeChat",
    r"D:\Program Files\Tencent\WeChat",
    r"D:\Program Files (x86)\Tencent\WeChat",
    r"E:\Program Files\Tencent\Weixin",
    r"E:\Program Files\Tencent\WeChat",
];

/// 从注册表、常见路径、运行中进程解析微信安装路径。
pub fn resolve() -> Result<WeChatInstallInfo, AppReopenError> {
    #[cfg(windows)]
    {
        for candidate in REGISTRY_CANDIDATES {
            if let Some(raw) = registry::read_string(candidate.root, candidate.sub_key, candidate.value)? {
                if let Some(info) = resolve_from_registry_value(&raw) {
                    return Ok(info);
                }
            }
        }

        for dir in COMMON_DIRS {
            if let Some(info) = resolve_from_directory(Path::new(dir)) {
                return Ok(info);
            }
        }

        if let Some(info) = resolve_from_running_process() {
            return Ok(info);
        }

        Err(AppReopenError::WeChatNotInstalled)
    }

    #[cfg(not(windows))]
    {
        let _ = ();
        Err(AppReopenError::UnsupportedPlatform)
    }
}

#[cfg(windows)]
fn resolve_from_registry_value(raw: &str) -> Option<WeChatInstallInfo> {
    let path = normalize_registry_path(raw);

    if path.extension().is_some_and(|ext| ext.eq_ignore_ascii_case("exe")) {
        return exe_to_info(&path);
    }

    resolve_from_directory(&path)
}

#[cfg(windows)]
fn normalize_registry_path(raw: &str) -> PathBuf {
    let mut path = raw.trim().trim_matches('"').to_string();
    // DisplayIcon 常为 "C:\...\WeChat.exe,0"
    if let Some((exe, _)) = path.split_once(',') {
        path = exe.to_string();
    }
    PathBuf::from(path)
}

#[cfg(windows)]
fn resolve_from_directory(dir: &Path) -> Option<WeChatInstallInfo> {
    if !dir.is_dir() {
        return None;
    }

    for exe in EXE_NAMES_V4 {
        let candidate = dir.join(exe);
        if candidate.is_file() {
            return exe_to_info(&candidate);
        }
    }

    for exe in EXE_NAMES_V3 {
        let candidate = dir.join(exe);
        if candidate.is_file() {
            return exe_to_info(&candidate);
        }
    }

    None
}

#[cfg(windows)]
fn resolve_from_running_process() -> Option<WeChatInstallInfo> {
    let names = ["Weixin.exe", "XWeChat.exe", "WeChat.exe"];
    for name in names {
        for pid in process::find_pids_by_names(&[name]) {
            if let Some(path) = process::exe_path_for_pid(pid) {
                if let Some(info) = exe_to_info(&path) {
                    return Some(info);
                }
            }
        }
    }
    None
}

#[cfg(windows)]
fn exe_to_info(exe: &Path) -> Option<WeChatInstallInfo> {
    if !exe.is_file() {
        return None;
    }

    let file_name = exe
        .file_name()
        .and_then(|n| n.to_str())
        .unwrap_or_default();

    let version = if file_name.eq_ignore_ascii_case("WeChat.exe") {
        WeChatVersion::V3
    } else {
        WeChatVersion::V4
    };

    Some(WeChatInstallInfo {
        exe_path: exe.to_string_lossy().into_owned(),
        display_name: "微信".into(),
        version: version.label().into(),
        wechat_version: version,
    })
}
