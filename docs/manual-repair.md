# Manual repair procedure

Use the automated script unless you need to inspect every command manually.

## Preconditions

- Windows 10 or 11.
- DataGrip has attempted integrated Codex installation at least once.
- The DataGrip-managed Node/npm runtime exists.
- DataGrip is closed.
- You know the ACP adapter version expected by your DataGrip registry, for example `1.1.9`.

## Variables

```powershell
$AcpRoot = "$env:LOCALAPPDATA\JetBrains\DataGrip2026.2\acp-agents"
$AgentVersion = '1.1.9'
$Runtime = Get-ChildItem "$AcpRoot\.runtimes\node" -Directory |
  Where-Object { Test-Path "$($_.FullName)\npm.cmd" } |
  Sort-Object { [version]$_.Name } -Descending |
  Select-Object -First 1
$Npm = "$($Runtime.FullName)\npm.cmd"
$Stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$CodexRoot = "$AcpRoot\codex-acp"
$Manual = "$CodexRoot\$AgentVersion.manual-$Stamp"
$Final = "$CodexRoot\$AgentVersion"
```

Adjust `DataGrip2026.2` if necessary.

## Stop stale ACP processes

```powershell
Get-CimInstance Win32_Process |
  Where-Object {
    ($_.ExecutablePath -and $_.ExecutablePath -like "$AcpRoot*") -or
    ($_.CommandLine -and $_.CommandLine -like "*$AcpRoot*")
  } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

## Create an isolated package root

```powershell
New-Item -ItemType Directory -Path $Manual -Force | Out-Null
@'
{
  "name": "datagrip-native-codex-acp-repair",
  "version": "1.0.0",
  "private": true
}
'@ | Set-Content "$Manual\package.json" -Encoding UTF8
```

## Install the ACP adapter with an explicit prefix

```powershell
& $Npm install `
  "--prefix=$Manual" `
  "@agentclientprotocol/codex-acp@$AgentVersion" `
  --include=optional `
  --no-audit `
  --no-fund
```

## Verify the launcher

```powershell
$Launcher = "$Manual\node_modules\.bin\codex-acp.cmd"
& $Launcher --version
```

## Verify the Windows binary

```powershell
$CodexPackage = Get-Content "$Manual\node_modules\@openai\codex\package.json" -Raw | ConvertFrom-Json
$CodexVersion = $CodexPackage.version
$CodexExe = Get-ChildItem "$Manual\node_modules" -Filter codex.exe -Recurse |
  Where-Object { $_.FullName -match 'win32-x64|x86_64-pc-windows' } |
  Select-Object -First 1
```

When the executable is missing:

```powershell
$WindowsAlias = "@openai/codex-win32-x64@npm:@openai/codex@${CodexVersion}-win32-x64"
& $Npm install "--prefix=$Manual" $WindowsAlias --include=optional --no-audit --no-fund
```

Then verify:

```powershell
$CodexExe = Get-ChildItem "$Manual\node_modules" -Filter codex.exe -Recurse |
  Where-Object { $_.FullName -match 'win32-x64|x86_64-pc-windows' } |
  Select-Object -First 1
& $CodexExe.FullName --version
```

## Promote the installation

```powershell
if (Test-Path $Final) {
  Move-Item $Final "$Final.backup-$Stamp"
}
Move-Item $Manual $Final
```

Reopen DataGrip and test the integrated Codex agent in a new AI Chat.
