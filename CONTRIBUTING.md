# Contributing

Thank you for helping improve this workaround.

## Before opening an issue

1. Confirm that the integrated DataGrip Codex agent, not a custom ACP agent, is selected.
2. Run `scripts/Get-DataGripCodexAcpDiagnostics.ps1`.
3. Redact usernames, company names, repository names, database URLs, credentials, API keys, tokens, and AI chat text.
4. Include exact versions for Windows, DataGrip, AI Assistant, Node, npm, `codex-acp`, and Codex CLI.
5. State whether antivirus or endpoint protection quarantined any file.

## Pull requests

- Keep the English README as the primary documentation.
- Update `README.fa.md` when changing user-facing procedures.
- Do not hardcode usernames or machine-specific paths.
- Preserve timestamped backups and rollback behavior.
- Do not broaden the scripts to delete user-level `node_modules`, `package.json`, or credentials.
- Explain why a change is safe and how it was tested.

## Commit style

Use concise imperative subjects, for example:

```text
Add automatic managed runtime detection
Fix rollback version selection
Document Windows Defender false positives
```
