use crate::core::error::AppReopenError;

use windows::core::PCWSTR;
use windows::Win32::Foundation::ERROR_SUCCESS;
use windows::Win32::System::Environment::ExpandEnvironmentStringsW;
use windows::Win32::System::Registry::{
    RegCloseKey, RegOpenKeyExW, RegQueryValueExW, HKEY, HKEY_CURRENT_USER, KEY_READ, REG_EXPAND_SZ,
    REG_SZ, REG_VALUE_TYPE,
};

/// 读取注册表字符串（支持 REG_SZ / REG_EXPAND_SZ，自动展开环境变量）。
pub fn read_string(root: HKEY, sub_key: &str, value_name: &str) -> Result<Option<String>, AppReopenError> {
    let sub_key_wide = to_wide(sub_key);
    let value_wide = to_wide(value_name);

    unsafe {
        let mut hkey = HKEY::default();
        if RegOpenKeyExW(root, PCWSTR(sub_key_wide.as_ptr()), 0, KEY_READ, &mut hkey).is_err() {
            return Ok(None);
        }

        let mut type_id = REG_VALUE_TYPE(0);
        let mut byte_len = 0u32;
        let probe = RegQueryValueExW(
            hkey,
            PCWSTR(value_wide.as_ptr()),
            None,
            Some(&mut type_id),
            None,
            Some(&mut byte_len),
        );

        if probe != ERROR_SUCCESS || byte_len < 2 {
            let _ = RegCloseKey(hkey);
            return Ok(None);
        }

        let mut buffer = vec![0u8; byte_len as usize];
        let status = RegQueryValueExW(
            hkey,
            PCWSTR(value_wide.as_ptr()),
            None,
            Some(&mut type_id),
            Some(buffer.as_mut_ptr()),
            Some(&mut byte_len),
        );
        let _ = RegCloseKey(hkey);

        if status != ERROR_SUCCESS {
            return Ok(None);
        }

        if type_id != REG_SZ && type_id != REG_EXPAND_SZ {
            return Ok(None);
        }

        let mut value = decode_utf16(&buffer, byte_len);
        if type_id == REG_EXPAND_SZ {
            value = expand_env(&value);
        }
        value = value.trim().trim_matches('"').to_string();
        if value.is_empty() {
            return Ok(None);
        }
        Ok(Some(value))
    }
}

/// 兼容旧接口：仅 HKCU。
pub fn read_install_path(sub_key: &str, value_name: &str) -> Result<Option<String>, AppReopenError> {
    read_string(HKEY_CURRENT_USER, sub_key, value_name)
}

fn expand_env(input: &str) -> String {
    let wide = to_wide(input);
    unsafe {
        let needed = ExpandEnvironmentStringsW(PCWSTR(wide.as_ptr()), None);
        if needed == 0 {
            return input.to_string();
        }
        let mut buffer = vec![0u16; needed as usize];
        let len = ExpandEnvironmentStringsW(PCWSTR(wide.as_ptr()), Some(buffer.as_mut_slice()));
        if len == 0 {
            return input.to_string();
        }
        String::from_utf16_lossy(&buffer[..len as usize - 1])
    }
}

fn decode_utf16(buffer: &[u8], byte_len: u32) -> String {
    let wide: Vec<u16> = buffer
        .get(..byte_len as usize)
        .unwrap_or(buffer)
        .chunks_exact(2)
        .map(|c| u16::from_le_bytes([c[0], c[1]]))
        .take_while(|&c| c != 0)
        .collect();
    String::from_utf16_lossy(&wide)
}

fn to_wide(value: &str) -> Vec<u16> {
    value.encode_utf16().chain(std::iter::once(0)).collect()
}
