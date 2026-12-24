#Requires -Version 5.1
param([switch]$Live, [string]$Runner)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../yasb/services/wallhaven/Wallhaven.ps1"

function Assert($Condition, [string]$Message) { if (!$Condition) { throw $Message } }
function Expect-Failure([scriptblock]$Action) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    Assert $failed 'Expected the request to fail.'
}

$script:png = [Convert]::FromBase64String('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNwaDjwHwAFBAKAPJ4DgAAAAABJRU5ErkJggg==')
$script:jpeg = [byte[]]@(255, 216, 255, 224, 0, 16, 74, 70, 73, 70)
$script:downloads = 0
$script:brokenDownload = $false
$script:offline = $false
$script:curlStatus = '200'
$script:forcedCurlExit = 0
$script:uris = @()
$nativeCurl = ${function:Invoke-WallhavenCurl}
function Invoke-WallhavenCurl {
    param([string[]]$Arguments, [string]$ErrorFile)
    Assert ($Arguments -contains '--ipv4') 'Wallhaven requests must use IPv4.'
    Assert ($Arguments -notcontains '--insecure' -and $Arguments -contains '=https') 'HTTPS verification must remain enabled.'
    $Uri = $Arguments[-1]
    $OutFile = $Arguments[[Array]::IndexOf($Arguments, '--output') + 1]
    $script:uris += $Uri
    if ($script:offline) { return @{ ExitCode = 6; Status = '000' } }
    if ($script:forcedCurlExit) { return @{ ExitCode = $script:forcedCurlExit; Status = $script:curlStatus } }
    if ($script:curlStatus -ne '200') { return @{ ExitCode = 0; Status = $script:curlStatus } }
    if ($Uri.StartsWith('https://th.wallhaven.cc/')) {
        [IO.File]::WriteAllBytes($OutFile, $script:jpeg)
    } elseif ($Uri.StartsWith('https://w.wallhaven.cc/')) {
        $script:downloads++
        if ($script:brokenDownload) { [IO.File]::WriteAllText($OutFile, 'not an image') }
        else { [IO.File]::WriteAllBytes($OutFile, $script:png) }
    } else { [IO.File]::WriteAllText($OutFile, ($script:response | ConvertTo-Json -Depth 8 -Compress)) }
    @{ ExitCode = 0; Status = '200' }
}

$temporaryRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work = Join-Path $temporaryRoot ('yacs-wallhaven-test-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
[void][IO.Directory]::CreateDirectory($work)
try {
    if (!$Runner) { $Runner = & "$PSScriptRoot/../Scripts/Build-Wallhaven.ps1" }
    $Runner = (Get-Item -LiteralPath $Runner).FullName
    $nativeFixture = & "$PSScriptRoot/Build-WallhavenFixture.ps1" -OutputPath (Join-Path $work 'WallhavenFixture.exe')
    $nativeFolder = Join-Path $work 'Native tests [x]'
    [void][IO.Directory]::CreateDirectory($nativeFolder)
    & $nativeFixture test $nativeFolder
    Assert ($LASTEXITCODE -eq 0) 'Compiled Wallhaven tests failed.'
    $invalid = & $Runner -Operation Invalid | ConvertFrom-Json
    Assert ($invalid.error -match 'Invalid Wallhaven operation') 'Compiled argument errors did not return JSON.'
    $item = @{
        id = 'abc123'; purity = 'sfw'; file_type = 'image/png'; file_size = $script:png.Length
        resolution = '1920x1080'; path = 'https://w.wallhaven.cc/full/ab/wallhaven-abc123.png'
        thumbs = @{ large = 'https://th.wallhaven.cc/lg/ab/abc123.jpg' }
    }
    $script:response = @{ data = @($item); meta = @{ current_page = 2; last_page = 4; total = 80 } }
    $Query = 'space & sky + "blue"'
    $Resolution = '1920x1080'
    $Categories = '100'
    $Sorting = 'relevance'
    $Page = 2
    $found = Search-Wallhaven
    Assert ($found.items.Count -eq 1 -and $found.page -eq 2 -and $found.lastPage -eq 4) 'Search pagination was lost.'
    Assert ($script:uris[-1].Contains('q=space%20%26%20sky%20%2B%20%22blue%22') -and
        $script:uris[-1].Contains('atleast=1920x1080') -and $script:uris[-1].Contains('purity=100')) 'Search parameters were not encoded.'
    $bad = $item.Clone()
    $bad.thumbs = @{ large = 'https://example.com/thumbnail.jpg' }
    $script:response.data = @($bad)
    Assert ((Search-Wallhaven).items.Count -eq 0) 'Unexpected thumbnail host was accepted.'
    $script:response.data = @()
    Assert ((Search-Wallhaven).items.Count -eq 0) 'Empty search results were rejected.'

    $Id = 'abc123'
    $Destination = Join-Path $work 'Thumbnails'
    $preview = Save-WallhavenThumbnail
    Assert ((Test-Path -LiteralPath $preview.path) -and !$preview.cached) 'Thumbnail was not cached.'
    $previousRequests = $script:uris.Count
    Assert ((Save-WallhavenThumbnail).cached -and $script:uris.Count -eq $previousRequests) 'Cached thumbnails were fetched again.'
    [IO.File]::WriteAllText($preview.path, 'invalid preview')
    Assert (!(Save-WallhavenThumbnail).cached) 'Invalid cached thumbnails were not refreshed.'

    $Operation = 'Download'
    $Id = 'abc123'
    $Destination = Join-Path $work 'Wall papers'
    $script:response = @{ data = $item }
    $saved = Save-WallhavenWallpaper
    Assert ((Test-Path -LiteralPath $saved.path) -and !$saved.cached) 'Download was not saved.'
    $cached = Save-WallhavenWallpaper
    Assert ($cached.cached -and $script:downloads -eq 1) 'Cached downloads were fetched again.'
    [IO.File]::WriteAllText($saved.path, 'my existing file')
    Expect-Failure { Save-WallhavenWallpaper }
    Assert ([IO.File]::ReadAllText($saved.path) -eq 'my existing file') 'An existing file was overwritten.'

    $Id = 'def456'
    $item.id = $Id
    $item.path = 'https://w.wallhaven.cc/full/de/wallhaven-def456.png'
    $script:brokenDownload = $true
    Expect-Failure { Save-WallhavenWallpaper }
    Assert (!(Test-Path -LiteralPath (Join-Path $Destination 'wallhaven-def456.png'))) 'An incomplete download was published.'
    Assert (@(Get-ChildItem -LiteralPath $Destination -Filter '*.part' -Force).Count -eq 0) 'Partial files were not cleaned up.'
    $item.path = 'https://example.com/image.png'
    Expect-Failure { Save-WallhavenWallpaper }
    $script:offline = $true
    $failure = Invoke-Wallhaven | ConvertFrom-Json
    Assert ($failure.error -match 'connection' -and $failure.retryAfter -eq 0) 'Offline failure was not reported.'
    $script:offline = $false
    $script:curlStatus = '429'
    $failure = Invoke-Wallhaven | ConvertFrom-Json
    Assert ($failure.error -match 'limiting' -and $failure.retryAfter -eq 60) 'Rate limits were not reported.'
    $script:curlStatus = '403'
    $failure = Invoke-Wallhaven | ConvertFrom-Json
    Assert ($failure.error -match 'refused') 'HTTP failures were not reported.'
    $script:curlStatus = '200'
    $script:forcedCurlExit = 28
    $failure = Invoke-Wallhaven | ConvertFrom-Json
    Assert ($failure.error -match 'time' -and $failure.error -notmatch 'HTTP 200') 'A stalled response was reported as an HTTP success.'
    $script:forcedCurlExit = 0
    'Wallhaven tests passed: search, filters, pagination, downloads, cache, errors and file preservation.'

    if ($Live) {
        Set-Item -Path Function:Invoke-WallhavenCurl -Value $nativeCurl
        $Query = 'mountains'
        $Resolution = '1920x1080'
        $Categories = '111'
        $Sorting = 'relevance'
        $Page = 1
        $found = Search-Wallhaven
        Assert ($found.items.Count -gt 0) 'The live search did not return wallpapers.'
        $selected = $found.items | Where-Object { $_.size -gt 0 -and $_.size -le 5MB } | Sort-Object size | Select-Object -First 1
        Assert ($null -ne $selected) 'The live search did not return a wallpaper under 5 MB for the download check.'
        $Id = $selected.id
        $Destination = Join-Path $work 'Live previews'
        $preview = Save-WallhavenThumbnail
        Assert ((Test-Path -LiteralPath $preview.path) -and (Save-WallhavenThumbnail).cached) 'The live thumbnail could not be loaded from cache.'
        $Destination = Join-Path $work 'Live wallpapers'
        $saved = Save-WallhavenWallpaper
        Assert ((Test-Path -LiteralPath $saved.path) -and (Get-Item -LiteralPath $saved.path).Length -eq $selected.size) 'The live download was not saved completely.'
        $cached = Save-WallhavenWallpaper
        Assert ($cached.cached) 'The live cached wallpaper was downloaded again.'
        "Live Wallhaven check passed: $($found.items.Count) results, thumbnail cached, wallpaper $Id downloaded ($($selected.size) bytes), cached copy verified."

        $nativeSearch = & $Runner -Operation Search -Query mountains -Resolution 1920x1080 -Sorting relevance | ConvertFrom-Json
        Assert (!$nativeSearch.error -and $nativeSearch.items.Count -gt 0) ("Compiled live search failed: " + $nativeSearch.error)
        $nativeItem = $nativeSearch.items | Where-Object { $_.size -gt 0 -and $_.size -le 5MB } | Sort-Object size | Select-Object -First 1
        Assert ($null -ne $nativeItem) 'Compiled search did not return an image under 5 MB.'
        $nativePreviewDir = Join-Path $work 'Native live previews'
        $nativePreview = & $Runner -Operation Thumbnail -Id $nativeItem.id -Destination $nativePreviewDir | ConvertFrom-Json
        Assert (!$nativePreview.error -and (Test-Path -LiteralPath $nativePreview.path)) ("Compiled preview failed: " + $nativePreview.error)
        $nativePreviewCached = & $Runner -Operation Thumbnail -Id $nativeItem.id -Destination $nativePreviewDir | ConvertFrom-Json
        Assert $nativePreviewCached.cached 'Compiled preview did not reuse the cached file.'
        $nativeWallpaperDir = Join-Path $work 'Native live wallpapers'
        $nativeSaved = & $Runner -Operation Download -Id $nativeItem.id -Destination $nativeWallpaperDir | ConvertFrom-Json
        Assert (!$nativeSaved.error -and (Test-Path -LiteralPath $nativeSaved.path) -and (Get-Item -LiteralPath $nativeSaved.path).Length -eq $nativeItem.size) ("Compiled download failed: " + $nativeSaved.error)
        $nativeCached = & $Runner -Operation Download -Id $nativeItem.id -Destination $nativeWallpaperDir | ConvertFrom-Json
        Assert $nativeCached.cached 'Compiled wallpaper did not reuse the cached file.'
        "Compiled live Wallhaven check passed: $($nativeSearch.items.Count) results, preview and wallpaper $($nativeItem.id) downloaded and reused."
    }
} finally {
    $resolved = [IO.Path]::GetFullPath($work)
    if (!$resolved.StartsWith($temporaryRoot, [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetFileName($resolved) -notlike 'yacs-wallhaven-test-*') { throw 'Unexpected test cleanup path.' }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
