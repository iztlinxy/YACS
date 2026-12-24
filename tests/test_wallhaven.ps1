#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../yasb/services/wallhaven/Wallhaven.ps1"

function Assert($Condition, [string]$Message) { if (!$Condition) { throw $Message } }
function Expect-Failure([scriptblock]$Action) {
    $failed = $false
    try { & $Action } catch { $failed = $true }
    Assert $failed 'Expected the request to fail.'
}

$script:png = [Convert]::FromBase64String('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNwaDjwHwAFBAKAPJ4DgAAAAABJRU5ErkJggg==')
$script:downloads = 0
$script:brokenDownload = $false
$script:offline = $false
$script:uris = @()
function Invoke-WebRequest {
    param($Uri, [switch]$UseBasicParsing, $TimeoutSec, $MaximumRedirection, $UserAgent, $OutFile)
    $script:uris += $Uri
    if ($script:offline) { throw [Net.WebException]::new('Offline') }
    if ($OutFile) {
        $script:downloads++
        if ($script:brokenDownload) { [IO.File]::WriteAllText($OutFile, 'not an image') }
        else { [IO.File]::WriteAllBytes($OutFile, $script:png) }
        return
    }
    @{ Content = ($script:response | ConvertTo-Json -Depth 8 -Compress) }
}

$temporaryRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work = Join-Path $temporaryRoot ('yacs-wallhaven-test-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
try {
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
    'Wallhaven tests passed: search, filters, pagination, downloads, cache, errors and file preservation.'
} finally {
    $resolved = [IO.Path]::GetFullPath($work)
    if (!$resolved.StartsWith($temporaryRoot, [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetFileName($resolved) -notlike 'yacs-wallhaven-test-*') { throw 'Unexpected test cleanup path.' }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
