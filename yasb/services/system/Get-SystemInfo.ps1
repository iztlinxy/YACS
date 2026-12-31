[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$bios = Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -ErrorAction SilentlyContinue
$os = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
$wm = Get-Command glazewm.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
[ordered]@{
    hostname = $env:COMPUTERNAME
    device = $bios.SystemProductName
    firmware = $bios.BIOSVersion
    release = $os.DisplayVersion
    build = $os.CurrentBuild
    wm = $wm.FileVersionInfo.ProductVersion
} | ConvertTo-Json -Compress
