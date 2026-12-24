#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Search', 'Download')][string]$Operation = 'Search',
    [string]$Query = '',
    [ValidateSet('', '1920x1080', '2560x1440', '3840x2160')][string]$Resolution = '',
    [ValidateSet('111', '100', '010', '001')][string]$Categories = '111',
    [ValidateSet('date_added', 'relevance', 'toplist', 'random')][string]$Sorting = 'date_added',
    [ValidateRange(1, 10000)][int]$Page = 1,
    [ValidatePattern('^[a-z0-9]{6}$')][string]$Id,
    [string]$Destination
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

function Test-WallhavenUrl([string]$Value, [string]$HostName) {
    $uri = $null
    [Uri]::TryCreate($Value, [UriKind]::Absolute, [ref]$uri) -and
        $uri.Scheme -eq 'https' -and $uri.Host -eq $HostName -and $uri.IsDefaultPort -and !$uri.UserInfo
}

function Get-WallhavenJson([string]$Uri) {
    $response = Invoke-WebRequest -UseBasicParsing -Uri $Uri -TimeoutSec 25 -MaximumRedirection 0 -UserAgent 'YACS-Wallhaven'
    try { ConvertFrom-Json -InputObject $response.Content }
    catch { throw 'Wallhaven returned an unreadable response. Try again.' }
}

function Search-Wallhaven {
    $uri = 'https://wallhaven.cc/api/v1/search?purity=100&categories=' + $Categories +
        '&sorting=' + $Sorting + '&order=desc&page=' + $Page + '&q=' + [Uri]::EscapeDataString($Query.Trim())
    if ($Resolution) { $uri += '&atleast=' + $Resolution }
    $response = Get-WallhavenJson $uri
    if ($null -eq $response.data -or $null -eq $response.meta.current_page -or $null -eq $response.meta.last_page) {
        throw 'Wallhaven returned an unreadable result list.'
    }
    $items = @(foreach ($item in $response.data) {
        if ($item.id -notmatch '^[a-z0-9]{6}$' -or $item.purity -ne 'sfw' -or
            !(Test-WallhavenUrl $item.thumbs.large 'th.wallhaven.cc') -or
            !(Test-WallhavenUrl $item.path 'w.wallhaven.cc') -or
            $item.file_type -notin 'image/jpeg', 'image/png') { continue }
        @{
            id = [string]$item.id
            thumbnail = [string]$item.thumbs.large
            resolution = [string]$item.resolution
            size = [long]$item.file_size
            url = 'https://wallhaven.cc/w/' + $item.id
        }
    })
    @{ items = $items; page = [int]$response.meta.current_page; lastPage = [Math]::Max(1, [int]$response.meta.last_page); total = [int]$response.meta.total }
}

function Test-WallhavenFile([string]$Path, [long]$Size, [string]$Extension) {
    if (!(Test-Path -LiteralPath $Path -PathType Leaf) -or (Get-Item -LiteralPath $Path).Length -ne $Size) { return $false }
    $stream = [IO.File]::OpenRead($Path)
    try {
        $header = New-Object byte[] 8
        if ($stream.Read($header, 0, 8) -lt 8) { return $false }
        if ($Extension -eq '.png') { return [BitConverter]::ToString($header) -eq '89-50-4E-47-0D-0A-1A-0A' }
        return $header[0] -eq 255 -and $header[1] -eq 216 -and $header[2] -eq 255
    } finally { $stream.Dispose() }
}

function Save-WallhavenWallpaper {
    if ($Id -notmatch '^[a-z0-9]{6}$' -or !$Destination) { throw 'Choose a wallpaper and a download folder.' }
    $item = (Get-WallhavenJson ('https://wallhaven.cc/api/v1/w/' + $Id)).data
    if ($item.id -ne $Id -or $item.purity -ne 'sfw' -or !(Test-WallhavenUrl $item.path 'w.wallhaven.cc') -or
        $item.file_type -notin 'image/jpeg', 'image/png' -or $item.file_size -le 0 -or $item.file_size -gt 50MB) {
        throw 'Wallhaven did not provide a supported wallpaper (JPG/PNG, up to 50 MB).'
    }
    $extension = if ($item.file_type -eq 'image/png') { '.png' } else { '.jpg' }
    $directory = [IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($Destination))
    [void][IO.Directory]::CreateDirectory($directory)
    $target = Join-Path $directory ('wallhaven-' + $Id + $extension)
    if (Test-Path -LiteralPath $target) {
        if (!(Test-WallhavenFile $target $item.file_size $extension)) {
            throw 'A different or incomplete file already exists at the download path. Rename it and try again.'
        }
        return @{ path = $target; id = $Id; cached = $true }
    }
    $temporary = Join-Path $directory ('.wallhaven-' + $Id + '-' + [Guid]::NewGuid().ToString('N') + '.part')
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $item.path -OutFile $temporary -TimeoutSec 90 -MaximumRedirection 0 -UserAgent 'YACS-Wallhaven'
        if (!(Test-WallhavenFile $temporary $item.file_size $extension)) { throw 'The wallpaper download was incomplete or was not an image. Try again.' }
        Move-Item -LiteralPath $temporary -Destination $target
        @{ path = $target; id = $Id; cached = $false }
    } finally {
        if (Test-Path -LiteralPath $temporary -PathType Leaf) { Remove-Item -LiteralPath $temporary -Force }
    }
}

function Invoke-Wallhaven {
    try {
        $result = if ($Operation -eq 'Search') { Search-Wallhaven } else { Save-WallhavenWallpaper }
        $result | ConvertTo-Json -Depth 6 -Compress
    } catch {
        $status = 0
        if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
        $message = if ($status -eq 429) { 'Wallhaven is limiting requests. Wait a minute and try again.' }
            elseif ($status -eq 404) { 'This wallpaper is no longer available on Wallhaven.' }
            elseif ($status -eq 403) { 'Wallhaven refused the connection. Try again later.' }
            elseif ($status) { "Wallhaven returned HTTP $status. Try again later." }
            elseif ($_.Exception -is [Net.WebException]) { 'Could not reach Wallhaven. Check your connection and try again.' }
            else { $_.Exception.Message }
        @{ error = $message; retryAfter = $(if ($status -eq 429) { 60 } else { 0 }) } | ConvertTo-Json -Compress
    }
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Wallhaven }
