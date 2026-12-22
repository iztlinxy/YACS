import QtQml
import Yasb

Process {
    // Read the script relative to this service, including in paths with spaces.
    command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
              "-Command", FileStore.read(Qt.resolvedUrl("Get-Hardware.ps1").toString())]
    format: "json"
    timeout: 5000
}
