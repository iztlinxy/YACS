import Yasb
import "../../settings"

QuickLaunchSearch {
    maxResults: Desktop.resultLimit
    providers: {
        const config = {}
        const disabled = ["bookmarks", "color", "binance", "currency", "dev_tools",
            "github_notifications", "hacker_news", "ip_info", "kill_process",
            "port_viewer", "settings", "snippets", "ssh", "system_commands", "vscode",
            "windows_terminal", "world_clock", "wsl"]
        disabled.forEach(name => config[name] = { enabled: false })
        config.clipboard_history = { enabled: Desktop.enabled("clipboardHistory"), prefix: Desktop.prefixes.clipboard,
                                     max_items: 30, show_preview: true }
        config.apps = { enabled: false }
        config.emoji = { enabled: Desktop.enabled("launcherEmoji"), prefix: Desktop.prefixes.emoji }
        config.file_search = { enabled: Desktop.enabled("launcherFiles"), prefix: Desktop.prefixes.files,
                               backend: "disk", show_path: true, show_preview: false }
        config.web_search = { enabled: Desktop.enabled("launcherWeb"), prefix: Desktop.prefixes.web, engine: "google" }
        config.calculator = { enabled: true, prefix: Desktop.prefixes.calculator }
        config.window_switcher = { enabled: true, prefix: Desktop.prefixes.windows }
        config.unit_converter = { enabled: true, prefix: Desktop.prefixes.units }
        return config
    }
}
