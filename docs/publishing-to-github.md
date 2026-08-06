# Publishing this project to GitHub

## Recommended repository settings

- **Repository name:** `datagrip-codex-acp-windows-fix`
- **Visibility:** Public
- **Description:** `Windows diagnostics and repair toolkit for JetBrains DataGrip's integrated Codex ACP installation failure.`
- **Topics:** `datagrip`, `jetbrains`, `codex`, `openai`, `acp`, `powershell`, `windows`, `troubleshooting`, `ai-assistant`
- **Default branch:** `main`
- **Issues:** Enabled
- **Discussions:** Optional
- **Private vulnerability reporting:** Recommended

## Create an empty repository on GitHub

Create the repository without adding a README, license, or `.gitignore`, because those files already exist in this project.

## Push with Git

From the extracted project directory:

```powershell
git init
git add .
git commit -m "Publish DataGrip Codex ACP Windows fix"
git branch -M main
git remote add origin https://github.com/mojabarati/datagrip-codex-acp-windows-fix.git
git push -u origin main
```

For SSH:

```powershell
git remote add origin git@github.com:mojabarati/datagrip-codex-acp-windows-fix.git
git push -u origin main
```

## Suggested first release

Create release `v1.0.0` with title:

```text
v1.0.0 — Initial Windows repair toolkit
```

Suggested release notes:

```markdown
Initial public release.

- English and Persian documentation
- Redacted diagnostics script
- Native Codex ACP repair script
- Installation verification script
- Rollback script
- Root-cause analysis and troubleshooting guide

Tested with DataGrip 2026.2.2 on Windows 10. This is a community workaround, not an official JetBrains or OpenAI patch.
```

## Post-publish checklist

- Replace `mojabarati` in both README files.
- Add the repository topics.
- Enable Issues.
- Enable private vulnerability reporting.
- Create release `v1.0.0`.
- Add one redacted screenshot of the original error and one screenshot of successful verification, if available.
- Do not upload raw ACP logs without redaction.
