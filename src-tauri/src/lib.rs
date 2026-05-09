use serde::Serialize;
use std::process::Command;

#[derive(Serialize, Clone)]
pub struct DetectedCLI {
    kind: String,
    path: String,
    version: Option<String>,
}

#[tauri::command]
fn detect_clis() -> Vec<DetectedCLI> {
    let agents = [
        ("claude", "claude"),
        ("codex", "codex"),
        ("gemini", "gemini"),
        ("cursor", "cursor-agent"),
    ];

    agents
        .iter()
        .filter_map(|(kind, binary)| {
            let which = Command::new("which").arg(binary).output().ok()?;
            if !which.status.success() {
                return None;
            }
            let path = String::from_utf8_lossy(&which.stdout).trim().to_string();
            let version = Command::new(binary)
                .arg("--version")
                .output()
                .ok()
                .and_then(|o| {
                    if o.status.success() {
                        Some(String::from_utf8_lossy(&o.stdout).trim().to_string())
                    } else {
                        None
                    }
                });

            Some(DetectedCLI {
                kind: kind.to_string(),
                path,
                version,
            })
        })
        .collect()
}

#[tauri::command]
fn get_home_dir() -> Option<String> {
    dirs::home_dir().map(|p| p.to_string_lossy().to_string())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_shell::init())
        .setup(|app| {
            if cfg!(debug_assertions) {
                app.handle().plugin(
                    tauri_plugin_log::Builder::default()
                        .level(log::LevelFilter::Info)
                        .build(),
                )?;
            }
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![detect_clis, get_home_dir])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
