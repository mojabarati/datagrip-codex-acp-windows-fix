# Troubleshooting decision tree

## 1. Does DataGrip show the exact start-configuration error?

```text
Failed to resolve agent start configuration for 'Codex'.
```

- **No:** This repository may not apply. Collect ACP logs first.
- **Yes:** Continue.

## 2. Does the managed npm runtime exist?

Expected pattern:

```text
%LOCALAPPDATA%\JetBrains\DataGrip*\acp-agents\.runtimes\node\<VERSION>\npm.cmd
```

- **No:** Trigger the integrated Codex installation once and wait for runtime download.
- **Yes:** Run the diagnostics script.

## 3. Does npm version run successfully?

```powershell
& '<PATH_TO_NPM.CMD>' --version
```

- **No:** The managed runtime itself is damaged. Use DataGrip's clear-runtime action after all managed Node processes are stopped, then retry.
- **Yes:** Continue.

## 4. Is an ACP-related `node.exe` still active after closing DataGrip?

- **Yes:** Stop only the process whose executable or command line points into the DataGrip `acp-agents` directory.
- **No:** Continue.

## 5. Does an `.incomplete` directory exist?

Example:

```text
codex-acp\1.1.9.incomplete
```

- **Yes:** Preserve or remove it after stopping the locking process.
- **No:** Continue.

## 6. Does `npm prefix` from an empty descendant directory resolve to `%USERPROFILE%`?

- **Yes:** A parent `package.json` or `node_modules` is influencing npm local-root selection. Do not delete user files. Use the repair script, which forces an isolated `--prefix`.
- **No:** The explicit-prefix repair may still work, but inspect npm logs for proxy, certificate, antivirus, or package errors.

## 7. Does the ACP launcher exist after repair?

Expected:

```text
<ACP_ROOT>\codex-acp\<VERSION>\node_modules\.bin\codex-acp.cmd
```

- **No:** Read the latest npm debug log.
- **Yes:** Run `codex-acp.cmd --version`.

## 8. Does the native Windows Codex executable exist?

Search under:

```text
<ACP_ROOT>\codex-acp\<VERSION>\node_modules
```

- **No:** Check antivirus quarantine and install the matching Windows x64 alias package.
- **Yes:** Run `codex.exe --version`.

## 9. Does DataGrip still reinstall the agent?

The directory version may not match the registry version DataGrip expects. Inspect ACP logs for:

```text
Installing package '@agentclientprotocol/codex-acp@<VERSION>'
```

Rerun the repair with that exact `-AgentVersion`.

## 10. Does Codex start but database tools are unavailable?

This is a separate configuration issue. Enable DataGrip's MCP Server, add the generated HTTP Stream configuration to AI Assistant MCP settings, enable passing custom MCP servers, and use Auto-Configure for Codex.
