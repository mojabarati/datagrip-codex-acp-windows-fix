# راهنمای Troubleshooting

## ۱. آیا خطای Start Configuration وجود دارد؟

```text
Failed to resolve agent start configuration for 'Codex'.
```

اگر خطا متفاوت است، ابتدا ACP Logs را بررسی کن.

## ۲. آیا npm داخلی DataGrip وجود دارد؟

مسیر مورد انتظار:

```text
%LOCALAPPDATA%\JetBrains\DataGrip*\acp-agents\.runtimes\node\<VERSION>\npm.cmd
```

در صورت نبودن، نصب Codex را یک‌بار در DataGrip Trigger کن.

## ۳. آیا npm اجرا می‌شود؟

اگر `npm.cmd --version` خطا دارد، Runtime داخلی مشکل دارد. ابتدا Processهای Node مربوط به ACP را Stop و سپس Runtime را Reset کن.

## ۴. آیا بعد از بستن DataGrip هنوز `node.exe` فعال است؟

فقط Processی را Stop کن که Path یا Command Line آن داخل `acp-agents` است.

## ۵. آیا پوشه `.incomplete` وجود دارد؟

بعد از توقف Process قفل‌کننده، پوشه را Backup یا حذف کن.

## ۶. آیا npm prefix به `%USERPROFILE%` resolve می‌شود؟

فایل‌های کاربر را حذف نکن. Script Repair از `--prefix` صریح استفاده می‌کند و این رفتار را Bypass می‌کند.

## ۷. آیا Launcher ساخته شده است؟

مسیر مورد انتظار:

```text
<ACP_ROOT>\codex-acp\<VERSION>\node_modules\.bin\codex-acp.cmd
```

## ۸. آیا `codex.exe` مخصوص Windows وجود دارد؟

اگر وجود ندارد، Antivirus Quarantine را بررسی کن. Script Repair Alias متناظر Windows x64 را نصب می‌کند.

## ۹. آیا DataGrip دوباره نصب را شروع می‌کند؟

احتمالاً Final Directory Version با Registry Version یکسان نیست. نسخه دقیق را از ACP Log پیدا و با `-AgentVersion` استفاده کن.

## ۱۰. Codex اجرا می‌شود ولی Database Tools ندارد

این مسئله جداست. MCP Server داخلی DataGrip، HTTP Stream Config، Pass custom MCP servers و Auto-Configure برای Codex را تنظیم کن.
