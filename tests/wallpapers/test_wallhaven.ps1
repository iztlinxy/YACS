#Requires -Version 5.1
param([switch]$Live, [string]$Runner)
$ErrorActionPreference = 'Stop'
function Assert($Condition, [string]$Message) { if (!$Condition) { throw $Message } }

$temporaryRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work = Join-Path $temporaryRoot ('yacs-wallhaven-test-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
[void][IO.Directory]::CreateDirectory($work)
try {
    if (!$Runner) { $Runner = & "$PSScriptRoot/../../Scripts/Build-Wallhaven.ps1" }
    $Runner = (Get-Item -LiteralPath $Runner).FullName
    $fixture = & "$PSScriptRoot/../fixtures/Build-WallhavenFixture.ps1" -OutputPath (Join-Path $work 'WallhavenFixture.exe')
    $testFolder = Join-Path $work 'Tests [x]'
    [void][IO.Directory]::CreateDirectory($testFolder)
    & $fixture test $testFolder
    Assert ($LASTEXITCODE -eq 0) 'Compiled Wallhaven tests failed.'
    $invalid = & $Runner -Operation Invalid | ConvertFrom-Json
    Assert ($invalid.error -match 'Invalid Wallhaven operation') 'Argument errors did not return JSON.'

    if ($Live) {
        $found = & $Runner -Operation Search -Query mountains -Resolution 1920x1080 -Sorting relevance | ConvertFrom-Json
        Assert (!$found.error -and $found.items.Count -gt 0) ("Live search failed: " + $found.error)
        $item = $found.items | Where-Object { $_.size -gt 0 -and $_.size -le 5MB } | Sort-Object size | Select-Object -First 1
        Assert ($null -ne $item) 'Search did not return an image under 5 MB.'
        $previewDir = Join-Path $work 'Live previews'
        $preview = & $Runner -Operation Thumbnail -Id $item.id -Destination $previewDir | ConvertFrom-Json
        Assert (!$preview.error -and (Test-Path -LiteralPath $preview.path)) ("Preview failed: " + $preview.error)
        $previewCached = & $Runner -Operation Thumbnail -Id $item.id -Destination $previewDir | ConvertFrom-Json
        Assert $previewCached.cached 'Preview did not reuse the cached file.'
        $wallpaperDir = Join-Path $work 'Live wallpapers'
        $saved = & $Runner -Operation Download -Id $item.id -Destination $wallpaperDir | ConvertFrom-Json
        Assert (!$saved.error -and (Test-Path -LiteralPath $saved.path) -and (Get-Item -LiteralPath $saved.path).Length -eq $item.size) ("Download failed: " + $saved.error)
        $cached = & $Runner -Operation Download -Id $item.id -Destination $wallpaperDir | ConvertFrom-Json
        Assert $cached.cached 'Wallpaper did not reuse the cached file.'
        "Live Wallhaven check passed: $($found.items.Count) results, preview and wallpaper $($item.id) downloaded and reused."
    }
} finally {
    $resolved = [IO.Path]::GetFullPath($work)
    if ([IO.Path]::GetDirectoryName($resolved).TrimEnd('\') -ne $temporaryRoot.TrimEnd('\') -or
        [IO.Path]::GetFileName($resolved) -notmatch '\Ayacs-wallhaven-test-[a-f0-9]{12}\z') { throw 'Unexpected test cleanup path.' }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
