import Yasb
import "../../settings"

QuickLaunchSearch {
    maxResults: 40
    providers: {
        const config = {}
        const disabled = ["bookmarks", "color", "binance", "currency", "dev_tools",
            "emoji", "file_search", "github_notifications", "hacker_news", "ip_info", "kill_process",
            "port_viewer", "settings", "snippets", "ssh", "system_commands", "vscode",
            "web_search", "windows_terminal", "world_clock", "wsl"]
        disabled.forEach(name => config[name] = { enabled: false })
        config.clipboard_history = { enabled: Desktop.enabled("clipboardHistory"), prefix: "cb",
                                     max_items: 30, show_preview: true }
        config.apps = { enabled: true, prefix: "*", show_recent: false, show_description: true }
        config.calculator = { enabled: true, prefix: "=" }
        config.window_switcher = { enabled: true, prefix: "@" }
        config.unit_converter = { enabled: true, prefix: "~" }
        return config
    }
}
