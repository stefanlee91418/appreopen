use crate::core::error::AppReopenError;

use windows::Win32::Foundation::{GetLastError, HANDLE, LUID};
use windows::Win32::Security::{
    AdjustTokenPrivileges, AllocateAndInitializeSid, CheckTokenMembership, FreeSid,
    LookupPrivilegeValueW, PSID, SE_PRIVILEGE_ENABLED, SID_IDENTIFIER_AUTHORITY,
    TOKEN_ADJUST_PRIVILEGES, TOKEN_PRIVILEGES, TOKEN_QUERY,
};
use windows::Win32::System::Threading::{GetCurrentProcess, OpenProcessToken};

const SE_DEBUG_NAME: &str = "SeDebugPrivilege";

/// 尝试启用 SeDebugPrivilege，便于枚举其他进程句柄。失败时不阻断流程。
pub fn enable_debug_privilege() -> Result<(), AppReopenError> {
    let _ = is_elevated();

    unsafe {
        let mut token = HANDLE::default();
        OpenProcessToken(
            GetCurrentProcess(),
            TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY,
            &mut token,
        )
        .map_err(|_| AppReopenError::AccessDenied)?;

        let name_wide = to_wide(SE_DEBUG_NAME);
        let mut luid = LUID::default();
        LookupPrivilegeValueW(None, windows::core::PCWSTR(name_wide.as_ptr()), &mut luid)
            .map_err(|_| AppReopenError::AccessDenied)?;

        let mut tp = TOKEN_PRIVILEGES {
            PrivilegeCount: 1,
            Privileges: [windows::Win32::Security::LUID_AND_ATTRIBUTES {
                Luid: luid,
                Attributes: SE_PRIVILEGE_ENABLED,
            }],
        };

        let adjusted = AdjustTokenPrivileges(token, false, Some(&mut tp), 0, None, None);
        let _ = windows::Win32::Foundation::CloseHandle(token);

        if adjusted.is_err() || GetLastError().0 != 0 {
            return Err(AppReopenError::AccessDenied);
        }
    }

    Ok(())
}

fn is_elevated() -> bool {
    unsafe {
        let mut admin_sid: PSID = PSID::default();
        let nt_authority = SID_IDENTIFIER_AUTHORITY {
            Value: [0, 0, 0, 0, 0, 5],
        };

        if AllocateAndInitializeSid(
            &nt_authority,
            2,
            32,
            544,
            0,
            0,
            0,
            0,
            0,
            0,
            &mut admin_sid,
        )
        .is_err()
        {
            return false;
        }

        let mut is_member = windows::Win32::Foundation::BOOL(0);
        let ok = CheckTokenMembership(None, admin_sid, &mut is_member);
        let _ = FreeSid(admin_sid);
        ok.is_ok() && is_member.as_bool()
    }
}

fn to_wide(value: &str) -> Vec<u16> {
    value.encode_utf16().chain(std::iter::once(0)).collect()
}
