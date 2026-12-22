$cpu = [Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0', 'ProcessorNameString', '')
$drives = foreach ($d in [IO.DriveInfo]::GetDrives()) {
    if ($d.DriveType -in 'Fixed','Removable' -and $d.IsReady -and $d.TotalSize -gt 0) {
        @{ name = $d.Name.TrimEnd('\'); total = $d.TotalSize; used = $d.TotalSize - $d.TotalFreeSpace }
    }
}
$temp = $null
foreach ($provider in 'LibreHardwareMonitor','OpenHardwareMonitor') {
    if (Get-Process -Name $provider -ErrorAction SilentlyContinue) {
        $sensor = Get-CimInstance -Namespace "root\$provider" -ClassName Sensor -Filter "SensorType='Temperature'" -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^CPU (Package|Core|CCD|Tctl)' -and $_.Value -gt 0 } |
            Sort-Object Value -Descending | Select-Object -First 1
        if ($sensor) { $temp = $sensor.Value; break }
    }
}
@{ cpu = $cpu.Trim(); system = $env:SystemDrive; drives = @($drives); temperature = $temp } | ConvertTo-Json -Depth 3 -Compress
