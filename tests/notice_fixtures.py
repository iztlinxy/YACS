"""In-memory adapters for notice tests; never read or change Windows services."""

from pathlib import Path
import shutil


def notice_engine(folder, settings_engine, copy_service, yasb):
    engine = settings_engine(folder, "{}")
    module = Path(folder) / "Yasb"
    adapters = {
        "NotificationCenter": '''import QtQml
QtObject {
    property var notifications: []
    property bool allowed: true
    property bool doNotDisturb: false
    property var lastActivated: null
    function refresh() {}
    function activate(id) { lastActivated = id }
}''',
        "DoNotDisturb": '''import QtQml
QtObject { property bool available: true; property bool active: false; signal statusChanged() }''',
        "GlazewmBindingModes": '''import QtQml
QtObject {
    property bool connected: true
    property bool active: false
    property string name: ""
    property string displayName: ""
    signal bindingModeChanged()
    signal connectionChanged()
}''',
        "PowerPlans": '''pragma Singleton
import QtQml
QtObject {
    property string activeId: "balanced"
    property var plans: [{id: "balanced", name: "Balanced"}, {id: "performance", name: "High performance"}]
    signal changed()
}''',
    }
    with (module / "qmldir").open("a") as file:
        for name, source in adapters.items():
            file.write(("singleton " if name == "PowerPlans" else "") + f"{name} 1.0 {name}.qml\n")
            (module / (name + ".qml")).write_text(source, encoding="utf-8")
    copy_service(folder, "Notices")
    copy_service(folder, "NoticeEvents")
    services = Path(folder) / "services"
    with (services / "qmldir").open("a") as file:
        file.write("singleton Utilities 1.0 Utilities.qml\n")
    (services / "Utilities.qml").write_text('''pragma Singleton
import QtQml
QtObject {
    property bool obsStarting: false
    property string obsStartMessage: ""
    signal areaRecorderOpened()
    property QtObject recorder: QtObject {
        property bool connected: true
        property var recording: ({active: false, paused: false})
        signal obsChanged()
    }
    property QtObject awake: QtObject {
        property bool running: false
        signal failed(string message)
    }
}''', encoding="utf-8")
    for name in ("settings", "components", "modules/controls"):
        shutil.copytree(yasb / name, Path(folder) / name)
    return engine
