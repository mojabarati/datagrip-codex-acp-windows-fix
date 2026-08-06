# Repair دستی

استفاده از Script خودکار توصیه می‌شود. این سند برای Review دقیق Commandها است.

## پیش‌نیازها

- Windows 10 یا 11؛
- شروع شدن نصب Codex داخلی حداقل یک‌بار؛
- وجود Runtime داخلی Node/npm؛
- بسته بودن DataGrip؛
- مشخص بودن نسخه ACP Adapter مورد انتظار DataGrip.

## روند

1. مسیر `acp-agents` و `npm.cmd` داخلی DataGrip را مشخص کن.
2. فقط Processهای Node مربوط به همان ACP Root را Stop کن.
3. یک Directory ایزوله با `package.json` خصوصی بساز.
4. `@agentclientprotocol/codex-acp` را با `--prefix` صریح نصب کن.
5. `codex-acp.cmd --version` را اجرا کن.
6. نسخه `@openai/codex` را از `package.json` بخوان.
7. وجود `codex.exe` مخصوص Windows x64 را بررسی کن.
8. در صورت نبودن Binary، Alias متناظر Windows را نصب کن.
9. `codex.exe --version` را اجرا کن.
10. از Final Directory قبلی Backup بگیر و نصب سالم را به Final Path منتقل کن.

Commandهای کامل در نسخه English سند قرار دارند: [../manual-repair.md](../manual-repair.md).
