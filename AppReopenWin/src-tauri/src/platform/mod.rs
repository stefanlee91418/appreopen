#[cfg(windows)]
pub mod win32;

#[cfg(not(windows))]
pub mod stub;
