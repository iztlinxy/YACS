#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Search', 'Download', 'Thumbnail')][string]$Operation = 'Search',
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

function Test-WallhavenUrl([string]$Value, [string]$HostName) {
    $uri = $null
    [Uri]::TryCreate($Value, [UriKind]::Absolute, [ref]$uri) -and
        $uri.Scheme -eq 'https' -and $uri.Host -eq $HostName -and $uri.IsDefaultPort -and !$uri.UserInfo
}

function Invoke-WallhavenCurl([string[]]$Arguments, [string]$ErrorFile) {
    $curl = Join-Path $env:SystemRoot 'System32/curl.exe'
    if (!(Test-Path -LiteralPath $curl -PathType Leaf)) { throw 'The Windows HTTPS client (curl.exe) was not found.' }
    # PowerShell 5.1 treats native stderr as an error record. Capture it separately
    # so curl's exit code and HTTP status remain available to the caller.
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $status = & $curl @Arguments 2> $ErrorFile
        $curlExit = $LASTEXITCODE
    } finally { $ErrorActionPreference = $previousPreference }
    @{ ExitCode = $curlExit; Status = ($status -join '').Trim() }
}

function Invoke-WallhavenRequest([string]$Uri, [string]$OutFile, [int]$TimeoutSec = 25, [long]$MaximumBytes = 50MB) {
    $errorFile = [IO.Path]::GetTempFileName()
    try {
        # IPv6 can resolve successfully while its route is unavailable. Use IPv4
        # for these requests without changing Windows networking or HTTPS checks.
        $curlArgs = @('--ipv4', '--silent', '--show-error', '--proto', '=https',
            '--connect-timeout', '8', '--max-time', [string]$TimeoutSec, '--max-filesize', [string]$MaximumBytes,
            '--user-agent', 'YACS-Wallhaven', '--output', $OutFile, '--write-out', '%{http_code}', '--', $Uri)
        $response = Invoke-WallhavenCurl $curlArgs $errorFile
        $status = 0
        if ($response.Status -match '^\d{3}$') { $status = [int]$response.Status }
        if ($response.ExitCode -eq 0 -and $status -eq 200) { return }
        $message = switch ([int]$response.ExitCode) {
            5 { 'Windows could not resolve the network proxy.' }
            6 { 'Windows could not resolve Wallhaven. Check your DNS connection and try again.' }
            7 { 'Could not connect to Wallhaven over IPv4. Check your connection and try again.' }
            28 { 'Wallhaven did not respond in time. Try again.' }
            35 { 'Windows could not establish an HTTPS connection to Wallhaven.' }
            60 { "Windows could not verify Wallhaven's HTTPS certificate." }
            63 { 'The image exceeds the download size limit.' }
            default { if ($status) { "Wallhaven returned HTTP $status." } else { 'Could not reach Wallhaven. Check your connection and try again.' } }
        }
        $failure = [Exception]::new($message)
        $failure.Data['WallhavenStatus'] = $status
        throw $failure
    } finally { Remove-Item -LiteralPath $errorFile -Force -ErrorAction SilentlyContinue }
}

function Get-WallhavenJson([string]$Uri) {
    $temporary = [IO.Path]::GetTempFileName()
    try {
        Invoke-WallhavenRequest $Uri $temporary
        try { ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($temporary)) }
        catch { throw 'Wallhaven returned an unreadable response. Try again.' }
    } finally { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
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
        Invoke-WallhavenRequest $item.path $temporary 90
        if (!(Test-WallhavenFile $temporary $item.file_size $extension)) { throw 'The wallpaper download was incomplete or was not an image. Try again.' }
        Move-Item -LiteralPath $temporary -Destination $target
        @{ path = $target; id = $Id; cached = $false }
    } finally {
        if (Test-Path -LiteralPath $temporary -PathType Leaf) { Remove-Item -LiteralPath $temporary -Force }
    }
}

function Save-WallhavenThumbnail {
    if ($Id -notmatch '^[a-z0-9]{6}$' -or !$Destination) { throw 'Choose a wallpaper and a thumbnail cache folder.' }
    $directory = [IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($Destination))
    [void][IO.Directory]::CreateDirectory($directory)
    $target = Join-Path $directory ($Id + '.jpg')
    if (Test-Path -LiteralPath $target -PathType Leaf) {
        $length = (Get-Item -LiteralPath $target).Length
        if ($length -le 2MB -and (Test-WallhavenFile $target $length '.jpg')) {
            return @{ path = $target; id = $Id; cached = $true }
        }
        Remove-Item -LiteralPath $target -Force
    }
    $temporary = Join-Path $directory ('.' + $Id + '-' + [Guid]::NewGuid().ToString('N') + '.part')
    try {
        $url = 'https://th.wallhaven.cc/lg/' + $Id.Substring(0, 2) + '/' + $Id + '.jpg'
        Invoke-WallhavenRequest $url $temporary 15 2MB
        $length = (Get-Item -LiteralPath $temporary).Length
        if ($length -gt 2MB -or !(Test-WallhavenFile $temporary $length '.jpg')) { throw 'The wallpaper preview was not a complete image.' }
        Move-Item -LiteralPath $temporary -Destination $target
        @{ path = $target; id = $Id; cached = $false }
    } finally {
        if (Test-Path -LiteralPath $temporary -PathType Leaf) { Remove-Item -LiteralPath $temporary -Force }
    }
}

function Invoke-Wallhaven {
    try {
        $result = switch ($Operation) {
            'Search' { Search-Wallhaven }
            'Download' { Save-WallhavenWallpaper }
            'Thumbnail' { Save-WallhavenThumbnail }
        }
        $result | ConvertTo-Json -Depth 6 -Compress
    } catch {
        $status = 0
        if ($_.Exception.Data.Contains('WallhavenStatus')) { $status = [int]$_.Exception.Data['WallhavenStatus'] }
        $message = if ($status -eq 429) { 'Wallhaven is limiting requests. Wait a minute and try again.' }
            elseif ($status -eq 404) { 'This wallpaper is no longer available on Wallhaven.' }
            elseif ($status -eq 403) { 'Wallhaven refused the connection. Try again later.' }
            elseif ($status -ge 300) { "Wallhaven returned HTTP $status. Try again later." }
            elseif ($_.Exception -is [Net.WebException]) { 'Could not reach Wallhaven. Check your connection and try again.' }
            else { $_.Exception.Message }
        @{ error = $message; retryAfter = $(if ($status -eq 429) { 60 } else { 0 }) } | ConvertTo-Json -Compress
    }
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-Wallhaven }
