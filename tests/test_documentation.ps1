#Requires -Version 5.1
<#
.SYNOPSIS
Checks the project layout, local documentation and skill links, and indexed Markdown pages.
.PARAMETER ConfigRoot
Repository root to check. Defaults to the parent of this tests directory.
#>
[CmdletBinding()]
param([string]$ConfigRoot)

$ErrorActionPreference = 'Stop'
if (!$ConfigRoot) { $ConfigRoot = Split-Path -Parent $PSScriptRoot }
$root = (Get-Item -LiteralPath $ConfigRoot).FullName
$prefix = $root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
$requiredDirectories = @(
    '.agents/skills', '.github/workflows', 'Scripts', 'tests', 'glazewm',
    'yasb/components', 'yasb/layouts', 'yasb/modules', 'yasb/services',
    'yasb/settings', 'yasb/themes', 'yasb/widgets', 'yasb/fonts',
    'docs/en', 'docs/es', 'docs/design', 'docs/benchmarks',
    'docs/releases', 'docs/previews', 'docs/licenses', 'docs/templates'
)
$requiredFiles = @(
    'README.md', 'AGENTS.md', 'LICENSE', 'version.json',
    '.agents/skills/yacs-design/SKILL.md', '.agents/skills/yacs-design/agents/openai.yaml',
    'yasb/config.yaml', 'glazewm/config.yaml', 'docs/README.md',
    'docs/en/README.md', 'docs/es/README.md', 'docs/design/README.md',
    'docs/benchmarks/README.md', 'docs/releases/README.md',
    'docs/previews/README.md', 'docs/templates/README.md',
    'docs/templates/document.md', 'docs/es/organizacion.md', 'docs/licenses/notices.md'
)
foreach ($directory in $requiredDirectories) {
    if (!(Test-Path -LiteralPath (Join-Path $root $directory) -PathType Container)) {
        throw "Missing project directory: $directory"
    }
}
foreach ($file in $requiredFiles) {
    if (!(Test-Path -LiteralPath (Join-Path $root $file) -PathType Leaf)) {
        throw "Missing project file: $file"
    }
}

$documents = @((Get-Item -LiteralPath (Join-Path $root 'README.md')))
$documents += Get-Item -LiteralPath (Join-Path $root 'AGENTS.md')
$documents += @(Get-ChildItem -LiteralPath (Join-Path $root 'docs') -Filter '*.md' -File -Recurse -Force)
$documents += @(Get-ChildItem -LiteralPath (Join-Path $root '.agents/skills') -Filter '*.md' -File -Recurse -Force)
$graph = @{}
$failures = [Collections.Generic.List[string]]::new()
$linkCount = 0
$patterns = @(
    '!?(?:\[[^\]\r\n]*\])\(\s*<?(?<path>[^)\s>]+)>?(?:\s+"[^"]*")?\s*\)',
    '(?i)(?:href|src)\s*=\s*["''](?<path>[^"'']+)["'']'
)
foreach ($document in $documents) {
    $graph[$document.FullName] = [Collections.Generic.List[string]]::new()
    $fence = ''
    foreach ($line in (Get-Content -LiteralPath $document.FullName -Encoding UTF8)) {
        if ($line -match '^\s*(`{3,}|~{3,})') {
            $marker = $matches[1]
            if (!$fence) { $fence = $marker }
            elseif ($marker[0] -eq $fence[0] -and $marker.Length -ge $fence.Length) { $fence = '' }
            continue
        }
        if ($fence) { continue }
        foreach ($pattern in $patterns) {
            foreach ($match in [regex]::Matches($line, $pattern)) {
                $link = $match.Groups['path'].Value
                if ($link -match '^(?:[a-z][a-z0-9+.-]*:|//|#)' ) { continue }
                $path = [Uri]::UnescapeDataString(($link -split '[#?]', 2)[0])
                if (!$path) { continue }
                $linkCount++
                $target = [IO.Path]::GetFullPath((Join-Path $document.DirectoryName $path))
                if (!$target.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -and $target -ne $root) {
                    $failures.Add("Link outside repository in $($document.FullName): $link")
                } elseif (!(Test-Path -LiteralPath $target)) {
                    $failures.Add("Broken local link in $($document.FullName): $link")
                } else {
                    $graph[$document.FullName].Add($target)
                }
            }
        }
    }
}

$pending = [Collections.Generic.Queue[string]]::new()
$visited = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$pending.Enqueue((Join-Path $root 'docs/README.md'))
while ($pending.Count) {
    $page = $pending.Dequeue()
    if (!$visited.Add($page) -or !$graph.ContainsKey($page)) { continue }
    foreach ($target in $graph[$page]) { $pending.Enqueue($target) }
}
foreach ($document in $documents) {
    if (!$visited.Contains($document.FullName)) {
        $failures.Add("Page not reachable from docs/README.md: $($document.FullName)")
    }
}
if ($failures.Count) { throw ($failures -join [Environment]::NewLine) }
"OK - project layout, $($documents.Count) indexed Markdown pages and $linkCount local links (paths only)."
