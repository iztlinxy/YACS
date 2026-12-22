# A temporary request owned by this process. Never edit the user's power plan.
[CmdletBinding()]
param(
    [ValidateRange(1, 3600)]
    [int]$Seconds = 3600
)

$ErrorActionPreference = 'Stop'
Add-Type -Namespace Iztli -Name Power -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern uint SetThreadExecutionState(uint flags);
'@

# ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED
$continuous = [uint32]2147483648
try {
    if ([Iztli.Power]::SetThreadExecutionState($continuous + 3) -eq 0) {
        throw 'Windows rejected the power request.'
    }
    Start-Sleep -Seconds $Seconds
} finally {
    [void][Iztli.Power]::SetThreadExecutionState($continuous)
}
