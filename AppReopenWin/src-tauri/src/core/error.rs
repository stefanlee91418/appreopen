use thiserror::Error;

#[derive(Debug, Error)]
pub enum AppReopenError {
    #[error("未安装微信")]
    WeChatNotInstalled,

    #[error("找不到进程：{0}")]
    ProcessNotFound(String),

    #[error("未找到微信单实例 Mutex，请以管理员身份运行 AppReopen 后再试")]
    MutexNotFound,

    #[error("启动失败，错误码 {0}")]
    LaunchFailed(u32),

    #[error("NT API 失败：{0}")]
    NtApiFailed(String),

    #[error("访问被拒绝，请尝试以管理员身份运行")]
    AccessDenied,

    #[error("配置错误：{0}")]
    Config(String),

    #[error("仅支持 Windows")]
    UnsupportedPlatform,

    #[error("{0}")]
    Other(String),
}

impl serde::Serialize for AppReopenError {
    fn serialize<S>(&self, serializer: S) -> Result<S::Ok, S::Error>
    where
        S: serde::Serializer,
    {
        serializer.serialize_str(self.to_string().as_ref())
    }
}
