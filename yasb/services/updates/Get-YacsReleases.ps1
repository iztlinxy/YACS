#Requires -Version 5.1

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$api = 'https://api.github.com/repos/iztlinxy/YACS/releases'
$options = @{
    UseBasicParsing = $true
    TimeoutSec = 20
    UserAgent = 'YACS-Updates'
    Headers = @{ Accept = 'application/vnd.github+json' }
}

function Get-ReleasePage([string]$Uri) {
    try {
        Invoke-WebRequest @options -Uri $Uri
    } catch [Net.WebException] {
        $failure = $_.Exception
        $status = [int]$failure.Response.StatusCode
        if ($status -notin 500, 502, 503, 504 -and
            $failure.Status -notin 'Timeout', 'ConnectFailure', 'ConnectionClosed', 'ReceiveFailure', 'SendFailure') {
            throw
        }
        Start-Sleep -Seconds 1
        Invoke-WebRequest @options -Uri $Uri
    }
}

try {
    $releases = [Collections.Generic.List[object]]::new()
    $page = 1
    do {
        $response = Get-ReleasePage "${api}?per_page=100&page=$page"
        if ($response.Content.TrimStart() -notmatch '^\[') { throw 'Expected a GitHub release list.' }
        foreach ($release in (ConvertFrom-Json -InputObject $response.Content)) {
            if ($null -eq $release) { continue }
            $releases.Add(@{
                tag_name = $release.tag_name
                draft = $release.draft
                prerelease = $release.prerelease
                assets = @($release.assets | Where-Object { $_ } | Select-Object name, state)
            })
        }
        $page++
    } while (($response.Headers['Link'] -join ',') -match '<[^>]+>;\s*rel="next"')
    @{ releases = $releases.ToArray() } | ConvertTo-Json -Depth 5 -Compress
} catch [Net.WebException] {
    $failure = $_.Exception
    $status = [int]$failure.Response.StatusCode
    $message = if ($status -eq 404) {
        'The YACS releases are unavailable on GitHub.'
    } elseif ($status -eq 429 -or ($status -eq 403 -and $failure.Response.Headers['X-RateLimit-Remaining'] -eq '0')) {
        'GitHub is limiting update checks. Try again later.'
    } elseif ($status) {
        "GitHub could not return the YACS releases (HTTP $status)."
    } else {
        switch ($failure.Status) {
            'Timeout' { 'GitHub did not respond in time.' }
            'NameResolutionFailure' { 'Windows could not resolve api.github.com.' }
            'ProxyNameResolutionFailure' { 'Windows could not resolve the network proxy.' }
            'TrustFailure' { "Windows could not verify GitHub's HTTPS certificate." }
            'SecureChannelFailure' { 'Windows could not establish an HTTPS connection to GitHub.' }
            default { 'Windows could not connect to GitHub.' }
        }
    }
    @{ error = $message } | ConvertTo-Json -Compress
} catch {
    @{ error = 'The Windows release check could not read the GitHub response.' } | ConvertTo-Json -Compress
}
