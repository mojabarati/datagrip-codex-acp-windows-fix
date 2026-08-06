[CmdletBinding()]
param(
    [Parameter()]
    [string]$AcpRoot,

    [Parameter()]
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Resolve-AcpRoot {
    param([string]$RequestedRoot)

    if ($RequestedRoot) {
        $resolved = [System.IO.Path]::GetFullPath($RequestedRoot)
        if (-not (Test-Path -LiteralPath $resolved -PathType Container)) {
            throw "The supplied ACP root does not exist: $resolved"
        }
        return $resolved
    }

    $candidate = Get-ChildItem -LiteralPath (Join-Path $env:LOCALAPPDATA 'JetBrains') -Directory -ErrorAction Stop |
        Where-Object { $_.Name -like 'DataGrip*' } |
        ForEach-Object {
            $path = Join-Path $_.FullName 'acp-agents'
            if (Test-Path -LiteralPath $path -PathType Container) { Get-Item -LiteralPath $path }
        } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1

    if (-not $candidate) { throw 'No DataGrip acp-agents directory was found.' }
    return $candidate.FullName
}

function Redact-Text {
    param([AllowEmptyString()][string]$Text)

    if ($null -eq $Text) { return '' }
    $redacted = $Text.Replace($env:USERPROFILE, '%USERPROFILE%')
    $redacted = $redacted.Replace($env:LOCALAPPDATA, '%LOCALAPPDATA%')
    return $redacted
}

$resolvedAcpRoot = Resolve-AcpRoot -RequestedRoot $AcpRoot
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if (-not $OutputPath) {
    $OutputPath = Join-Path (Get-Location) "datagrip-codex-acp-diagnostics-$stamp.txt"
}

$lines = New-Object System.Collections.Generic.List[string]
function Add-Line { param([string]$Value = '') $lines.Add((Redact-Text -Text $Value)) }

Add-Line 'DataGrip Codex ACP Windows Diagnostics'
Add-Line "Generated: $(Get-Date -Format o)"
Add-Line "Windows: $([Environment]::OSVersion.VersionString)"
Add-Line "PowerShell: $($PSVersionTable.PSVersion)"
Add-Line "ACP root: $resolvedAcpRoot"
Add-Line ''

Add-Line '[Managed runtimes]'
$nodeRoot = Join-Path $resolvedAcpRoot '.runtimes\node'
if (Test-Path -LiteralPath $nodeRoot -PathType Container) {
    foreach ($runtime in Get-ChildItem -LiteralPath $nodeRoot -Directory -ErrorAction SilentlyContinue) {
        $npm = Join-Path $runtime.FullName 'npm.cmd'
        Add-Line "Runtime: $($runtime.FullName)"
        if (Test-Path -LiteralPath $npm -PathType Leaf) {
            $npmVersion = (& $npm --version 2>&1 | Out-String).Trim()
            Add-Line "npm: $npmVersion"

            $probe = Join-Path $env:TEMP "datagrip-acp-prefix-probe-$stamp"
            New-Item -ItemType Directory -Path $probe -Force | Out-Null
            Push-Location $probe
            try {
                $prefix = (& $npm prefix 2>&1 | Out-String).Trim()
                $root = (& $npm root 2>&1 | Out-String).Trim()
                Add-Line "npm prefix from empty probe: $prefix"
                Add-Line "npm root from empty probe: $root"
            }
            finally {
                Pop-Location
                Remove-Item -LiteralPath $probe -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        else {
            Add-Line 'npm.cmd: missing'
        }
    }
}
else {
    Add-Line "Missing: $nodeRoot"
}
Add-Line ''

Add-Line '[Codex ACP directories]'
$codexRoot = Join-Path $resolvedAcpRoot 'codex-acp'
if (Test-Path -LiteralPath $codexRoot -PathType Container) {
    foreach ($item in Get-ChildItem -LiteralPath $codexRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name) {
        Add-Line "$($item.Name) | Modified=$($item.LastWriteTime.ToString('o'))"
    }
}
else {
    Add-Line "Missing: $codexRoot"
}
Add-Line ''

Add-Line '[Relevant processes]'
$processes = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object {
        ($_.ExecutablePath -and $_.ExecutablePath.StartsWith($resolvedAcpRoot, [System.StringComparison]::OrdinalIgnoreCase)) -or
        ($_.CommandLine -and $_.CommandLine -match '@agentclientprotocol[\\/]codex-acp') -or
        ($_.CommandLine -and $_.CommandLine -like "*$resolvedAcpRoot*")
    }
if ($processes) {
    foreach ($process in $processes) {
        Add-Line "Name=$($process.Name) PID=$($process.ProcessId) ParentPID=$($process.ParentProcessId)"
        Add-Line "Executable=$($process.ExecutablePath)"
        Add-Line "CommandLine=$($process.CommandLine)"
    }
}
else {
    Add-Line 'None'
}
Add-Line ''

Add-Line '[Latest npm logs]'
$npmLogs = Get-ChildItem -LiteralPath $nodeRoot -Filter '*-debug-*.log' -File -Recurse -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 3
if ($npmLogs) {
    foreach ($log in $npmLogs) {
        Add-Line "$($log.FullName) | Modified=$($log.LastWriteTime.ToString('o'))"
    }
}
else {
    Add-Line 'None found'
}
Add-Line ''

Add-Line '[Important privacy note]'
Add-Line 'This report intentionally excludes database URLs, credentials, auth files, project files, and AI chat text.'

$parent = Split-Path -Parent ([System.IO.Path]::GetFullPath($OutputPath))
if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
}

$lines | Set-Content -LiteralPath $OutputPath -Encoding UTF8
Write-Host "Diagnostic report created: $OutputPath" -ForegroundColor Green
Get-Content -LiteralPath $OutputPath
