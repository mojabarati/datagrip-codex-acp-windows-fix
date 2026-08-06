# DataGrip Codex ACP Windows Fix

[![Platform](https://img.shields.io/badge/platform-Windows-0078D4)](https://www.microsoft.com/windows)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)](https://learn.microsoft.com/powershell/)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

A reproducible diagnostic and repair toolkit for a Windows-specific failure where the **integrated Codex agent in JetBrains DataGrip** remains stuck on installation and repeatedly reports:

```text
The agent runtime may be corrupted.
Failed to resolve agent start configuration for 'Codex'.
```

> **Persian documentation:** [README.fa.md](README.fa.md)

## What this repository fixes

In the verified incident behind this repository:

1. DataGrip successfully downloaded and validated its managed Node.js runtime.
2. DataGrip started installing `@agentclientprotocol/codex-acp`.
3. The install exceeded the IDE's observed five-minute preparation window.
4. A remaining `node.exe` process kept the `.incomplete` staging directory locked.
5. npm resolved its local project root to `%USERPROFILE%`, so the ACP package was installed outside DataGrip's expected agent directory.
6. DataGrip could not build the agent start configuration and displayed the generic “runtime may be corrupted” message.

The repair script installs the ACP adapter with an explicit npm `--prefix`, verifies the bundled Windows Codex executable, backs up any existing DataGrip agent installation, and promotes the verified package to the directory expected by DataGrip.

## Tested environment

| Component | Verified value |
|---|---|
| Operating system | Windows 10 22H2, build 19045 |
| DataGrip | 2026.2.2, build `DB-262.9437.70` |
| JetBrains AI Assistant | `262.9437.70` |
| Managed Node.js | `24.13.0` |
| Managed npm | `11.6.2` |
| Codex ACP adapter | `@agentclientprotocol/codex-acp@1.1.9` |
| Bundled Codex CLI | `0.145.0` |

The scripts may work on Windows 11 and newer DataGrip versions, but those combinations are not yet verified. Other JetBrains IDEs can use ACP as well, but this repository is deliberately scoped to DataGrip.

## Safety and scope

The repair script:

- modifies only the selected DataGrip `acp-agents` directory;
- does **not** modify database connections, projects, SQL consoles, or database credentials;
- does **not** install a custom ACP agent;
- does **not** require pnpm;
- does **not** configure an external MCP server;
- creates timestamped backups before replacing an existing final agent directory;
- does not remove `%USERPROFILE%\node_modules` or other user-level npm project files.

Close DataGrip before running the repair. Review the script before execution in managed or corporate environments.

## Quick start

### 1. Download the repository

```powershell
git clone https://github.com/mojabarati/datagrip-codex-acp-windows-fix.git
cd datagrip-codex-acp-windows-fix
```

A ZIP download also works.

### 2. Let DataGrip attempt the native installation once

In DataGrip:

1. Open **AI Chat**.
2. Select the integrated **Codex** agent.
3. Accept the terms and click **Install and Continue**.
4. Wait until the failure appears.
5. Close DataGrip completely.

This step lets DataGrip create its managed Node/npm runtime and installation state.

### 3. Run diagnostics

```powershell
powershell.exe -NoProfile -File .\scripts\Get-DataGripCodexAcpDiagnostics.ps1
```

Expected indicators include:

- a valid DataGrip-managed `npm.cmd`;
- an `.incomplete` Codex ACP directory;
- a home-level npm prefix such as `%USERPROFILE%`;
- an active or stale `node.exe` process referencing `codex-acp`.

### 4. Run the repair

```powershell
powershell.exe -NoProfile -File .\scripts\Repair-DataGripCodexAcp.ps1
```

For the verified DataGrip registry version, the default ACP adapter version is `1.1.9`. To use another version:

```powershell
powershell.exe -NoProfile -File .\scripts\Repair-DataGripCodexAcp.ps1 -AgentVersion 1.1.9
```

If DataGrip is still running, close it manually. Alternatively, allow the script to close it:

```powershell
powershell.exe -NoProfile -File .\scripts\Repair-DataGripCodexAcp.ps1 -ForceCloseDataGrip
```

Successful completion ends with:

```text
=== DATAGRIP NATIVE CODEX READY ===
```

### 5. Verify the repaired installation

```powershell
powershell.exe -NoProfile -File .\scripts\Test-DataGripCodexAcp.ps1
```

A successful check ends with:

```text
RESULT: PASS
```

### 6. Start Codex in DataGrip

1. Reopen DataGrip normally.
2. Open a **new** AI Chat.
3. Select the integrated **Codex** agent.
4. Send:

```text
Reply only with OK.
```

5. Complete ChatGPT, JetBrains AI, or API-key authentication when prompted.

## Database tools after Codex starts

Codex running successfully does not automatically guarantee access to DataGrip database-specific tools. Follow JetBrains' current DataGrip/Codex MCP instructions:

1. Enable **Settings → Tools → MCP Server → Enable MCP Server**.
2. Copy the HTTP Stream configuration.
3. Add it under **Settings → Tools → AI Assistant → Model Context Protocol (MCP)**.
4. Enable **Pass custom MCP servers** for Codex.
5. Use **Auto-Configure** under the IDE MCP Server settings.

Use the port generated by your DataGrip instance; do not copy a port from another machine.

## How the repair works

```mermaid
flowchart TD
    A[DataGrip starts integrated Codex install] --> B[Managed Node and npm validated]
    B --> C[npm installs codex-acp]
    C --> D{Package appears in expected DataGrip path?}
    D -- No --> E[npm resolved another local prefix or install timed out]
    E --> F[Staging folder remains incomplete or locked]
    F --> G[DataGrip cannot resolve start configuration]
    G --> H[Repair script stops stale ACP processes]
    H --> I[Install codex-acp with explicit --prefix]
    I --> J[Verify codex-acp.cmd]
    J --> K[Verify Windows codex.exe]
    K --> L[Backup old final directory]
    L --> M[Promote verified installation]
    M --> N[Integrated Codex starts in DataGrip]
```

## Scripts

| Script | Purpose |
|---|---|
| `Get-DataGripCodexAcpDiagnostics.ps1` | Collects a redacted, non-secret diagnostic report. |
| `Repair-DataGripCodexAcp.ps1` | Performs the isolated native ACP repair. |
| `Test-DataGripCodexAcp.ps1` | Verifies the launcher, native executable, and expected directory layout. |
| `Restore-DataGripCodexAcp.ps1` | Restores the latest timestamped backup created by the repair script. |

## Rollback

Close DataGrip, then run:

```powershell
powershell.exe -NoProfile -File .\scripts\Restore-DataGripCodexAcp.ps1
```

The rollback script preserves the repaired directory under a timestamped `.failed-*` name and restores the newest `.backup-*` directory.

## Troubleshooting

### PowerShell blocks the downloaded scripts

Review the scripts first, then remove the download mark from this repository only:

```powershell
Get-ChildItem .\scripts\*.ps1 | Unblock-File
```

Do not weaken the machine-wide execution policy.

### No DataGrip ACP directory was found

Run the native Codex installation once inside DataGrip. If your JetBrains system directory is customized, provide the ACP root explicitly:

```powershell
.\scripts\Repair-DataGripCodexAcp.ps1 `
  -AcpRoot "D:\JetBrainsSystem\DataGrip2026.2\acp-agents"
```

### Managed npm was not found

DataGrip has not completed the managed runtime download. Reopen DataGrip, trigger Codex installation once, wait for the runtime download, close the IDE, and rerun diagnostics.

### `codex-acp.cmd` exists but `codex.exe` is missing

The script reads the installed `@openai/codex` version and explicitly installs the matching Windows x64 alias package. Check antivirus quarantine and rerun the repair.

### Access denied or directory in use

A stale DataGrip-managed Node process is still holding the directory. Close DataGrip and rerun with `-ForceCloseDataGrip`, or reboot Windows before retrying.

### The IDE immediately reinstalls Codex

Confirm that the final directory name exactly matches the agent version DataGrip expects. Check the current registry/log version and pass it using `-AgentVersion`.

See [docs/troubleshooting.md](docs/troubleshooting.md) for a longer decision tree.

## Root-cause evidence

The verified logs showed:

```text
Runtime validation passed: npx --version
Installing package '@agentclientprotocol/codex-acp@1.1.9'
Failed to clean up staging dir ...\1.1.9.incomplete
The process cannot access the file because it is being used by another process
Failed to resolve agent start configuration for 'Codex'.
```

A separate npm probe showed:

```text
npm prefix:
C:\Users\<USER>

npm root:
C:\Users\<USER>\node_modules
```

The successful workaround used an explicit isolated prefix and verified both:

```text
@agentclientprotocol/codex-acp 1.1.9
codex-cli 0.145.0
```

A sanitized sample is available at [examples/sanitized-acp.log](examples/sanitized-acp.log).

## Limitations

- This is a community workaround, not an official JetBrains or OpenAI patch.
- The failure may have other causes on other machines, including proxy policies, antivirus quarantine, corrupted archives, or incompatible plugin versions.
- Exact internal paths and package versions can change in future DataGrip releases.
- The scripts do not modify DataGrip's installed-agent state file. DataGrip must already recognize Codex as installed or have completed the terms/install UI flow.

## Official references

- [JetBrains: Codex in AI Assistant](https://www.jetbrains.com/help/ai-assistant/codex-agent.html)
- [JetBrains: Agent Client Protocol](https://www.jetbrains.com/help/ai-assistant/acp.html)
- [JetBrains: Activate agents](https://www.jetbrains.com/help/ai-assistant/activate-agents.html)
- [Agent Client Protocol: codex-acp](https://github.com/agentclientprotocol/codex-acp)
- [npm: folders and local prefix behavior](https://docs.npmjs.com/files/folders.html/)
- [npm: `npm prefix`](https://docs.npmjs.com/cli/v11/commands/npm-prefix/)

## Contributing

Bug reports and improvements are welcome. Before opening an issue:

1. Run the diagnostics script.
2. Remove usernames, project names, tokens, database URLs, and chat text.
3. Include DataGrip, AI Assistant, Node, npm, ACP adapter, and Windows versions.

See [CONTRIBUTING.md](CONTRIBUTING.md).

For repository creation and release steps, see [docs/publishing-to-github.md](docs/publishing-to-github.md).

## Disclaimer

This repository is not affiliated with, endorsed by, or maintained by JetBrains, OpenAI, npm, or the Agent Client Protocol project. Product and company names are trademarks of their respective owners.

## License

MIT. See [LICENSE](LICENSE).
