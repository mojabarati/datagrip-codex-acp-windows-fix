# رفع مشکل Codex ACP در DataGrip روی Windows

[English — Main documentation](README.md)

این Repository یک Toolkit قابل‌تکرار برای تشخیص و رفع خطایی در **Codex داخلی JetBrains DataGrip** روی Windows است که Agent در مرحله نصب می‌ماند و مرتباً پیام‌های زیر را نشان می‌دهد:

```text
The agent runtime may be corrupted.
Failed to resolve agent start configuration for 'Codex'.
```

## این پروژه چه مشکلی را حل می‌کند؟

در مورد واقعی و بررسی‌شده‌ای که مبنای این Repository است:

1. DataGrip توانست Node.js داخلی خود را دانلود و Validation کند.
2. نصب `@agentclientprotocol/codex-acp` شروع شد.
3. نصب از بازه تقریباً پنج‌دقیقه‌ای مشاهده‌شده در IDE عبور کرد.
4. یک Process باقی‌مانده از `node.exe` پوشه `.incomplete` را Lock کرد.
5. npm ریشه Local Project را به `%USERPROFILE%` تشخیص داد و Package را خارج از مسیر مورد انتظار DataGrip نصب کرد.
6. DataGrip نتوانست Agent Start Configuration را بسازد و پیام عمومی «Runtime may be corrupted» را نمایش داد.

اسکریپت Repair با استفاده از `--prefix` صریح، ACP Adapter را مستقیماً در مسیر مدیریت‌شده DataGrip نصب می‌کند، فایل Native مربوط به Windows را بررسی می‌کند، از نصب قبلی Backup می‌گیرد و نسخه سالم را در مسیر نهایی قرار می‌دهد.

## محیط تست‌شده

| جزء | مقدار بررسی‌شده |
|---|---|
| سیستم‌عامل | Windows 10 22H2، Build 19045 |
| DataGrip | 2026.2.2، Build `DB-262.9437.70` |
| JetBrains AI Assistant | `262.9437.70` |
| Node.js داخلی | `24.13.0` |
| npm داخلی | `11.6.2` |
| Codex ACP Adapter | `@agentclientprotocol/codex-acp@1.1.9` |
| Codex CLI | `0.145.0` |

ممکن است اسکریپت روی Windows 11 و نسخه‌های جدیدتر DataGrip نیز کار کند، اما این ترکیب‌ها هنوز Validation نشده‌اند. Scope اصلی این Repository فقط DataGrip است.

## محدوده و ایمنی

اسکریپت Repair:

- فقط پوشه `acp-agents` مربوط به DataGrip انتخاب‌شده را تغییر می‌دهد؛
- Database Connection، Project، SQL Console یا Credentialها را تغییر نمی‌دهد؛
- Custom Agent ایجاد نمی‌کند؛
- به pnpm نیاز ندارد؛
- MCP Server خارجی ایجاد نمی‌کند؛
- قبل از جایگزینی مسیر نهایی، Backup زمان‌دار می‌سازد؛
- فایل‌های npm در `%USERPROFILE%` را حذف یا جابه‌جا نمی‌کند.

قبل از اجرا DataGrip را کامل ببند. در محیط سازمانی ابتدا Script را Review کن.

## اجرای سریع

### ۱. دریافت Repository

```powershell
git clone https://github.com/mojabarati/datagrip-codex-acp-windows-fix.git
cd datagrip-codex-acp-windows-fix
```

دانلود ZIP نیز قابل استفاده است.

### ۲. یک‌بار اجازه بده نصب Native در DataGrip شروع شود

در DataGrip:

1. پنجره **AI Chat** را باز کن.
2. Agent داخلی **Codex** را انتخاب کن.
3. Terms را تأیید و **Install and Continue** را بزن.
4. صبر کن تا خطا نمایش داده شود.
5. DataGrip را کامل ببند.

این مرحله باعث می‌شود DataGrip Runtime داخلی Node/npm و Installation State را ایجاد کند.

### ۳. اجرای Diagnostics

```powershell
powershell.exe -NoProfile -File .\scripts\Get-DataGripCodexAcpDiagnostics.ps1
```

نشانه‌های رایج:

- وجود `npm.cmd` معتبر در Runtime داخلی DataGrip؛
- وجود پوشه `.incomplete`؛
- resolve شدن npm prefix به `%USERPROFILE%`؛
- وجود Process فعال یا باقی‌مانده `node.exe` مربوط به `codex-acp`.

### ۴. اجرای Repair

```powershell
powershell.exe -NoProfile -File .\scripts\Repair-DataGripCodexAcp.ps1
```

نسخه Default برای محیط تست‌شده `1.1.9` است. برای تعیین نسخه:

```powershell
powershell.exe -NoProfile -File .\scripts\Repair-DataGripCodexAcp.ps1 -AgentVersion 1.1.9
```

در صورتی که DataGrip هنوز باز است، آن را دستی ببند. یا اجازه بده Script آن را ببندد:

```powershell
powershell.exe -NoProfile -File .\scripts\Repair-DataGripCodexAcp.ps1 -ForceCloseDataGrip
```

خروجی موفق باید با این عبارت تمام شود:

```text
=== DATAGRIP NATIVE CODEX READY ===
```

### ۵. بررسی نصب

```powershell
powershell.exe -NoProfile -File .\scripts\Test-DataGripCodexAcp.ps1
```

خروجی موفق:

```text
RESULT: PASS
```

### ۶. اجرای Codex در DataGrip

1. DataGrip را معمولی باز کن.
2. یک **New Chat** بساز.
3. Agent داخلی **Codex** را انتخاب کن.
4. پیام زیر را بفرست:

```text
Reply only with OK.
```

5. در صورت نمایش Authentication، ورود با ChatGPT، JetBrains AI یا API Key را کامل کن.

## اتصال Codex به Database Tools

اجرای صحیح Codex به‌تنهایی به معنی دسترسی خودکار به ابزارهای Database نیست. مطابق Documentation فعلی JetBrains:

1. در **Settings → Tools → MCP Server** گزینه **Enable MCP Server** را فعال کن.
2. HTTP Stream Config را Copy کن.
3. آن را در **Settings → Tools → AI Assistant → Model Context Protocol (MCP)** اضافه کن.
4. گزینه **Pass custom MCP servers** را برای Codex فعال کن.
5. در صفحه MCP Server روی **Auto-Configure** برای Codex بزن.

Port هر سیستم ممکن است متفاوت باشد؛ مقدار تولیدشده توسط DataGrip خودت را استفاده کن.

## منطق Repair

```mermaid
flowchart TD
    A[شروع نصب Codex داخلی DataGrip] --> B[Validation موفق Node و npm]
    B --> C[شروع نصب codex-acp]
    C --> D{Package در مسیر مورد انتظار ساخته شد؟}
    D -- خیر --> E[resolve شدن prefix دیگر یا Timeout نصب]
    E --> F[باقی‌ماندن پوشه incomplete یا Lock شدن آن]
    F --> G[شکست Agent Start Configuration]
    G --> H[توقف Processهای باقی‌مانده ACP]
    H --> I[نصب با --prefix صریح]
    I --> J[بررسی codex-acp.cmd]
    J --> K[بررسی codex.exe مخصوص Windows]
    K --> L[Backup مسیر قبلی]
    L --> M[انتقال نصب سالم به مسیر نهایی]
    M --> N[اجرای Codex داخلی در DataGrip]
```

## اسکریپت‌ها

| Script | کاربرد |
|---|---|
| `Get-DataGripCodexAcpDiagnostics.ps1` | ساخت گزارش Diagnostics بدون Secret و با Redaction مسیر کاربر. |
| `Repair-DataGripCodexAcp.ps1` | Repair ایزوله Agent داخلی Codex. |
| `Test-DataGripCodexAcp.ps1` | بررسی Launcher، فایل Native و ساختار مسیر نهایی. |
| `Restore-DataGripCodexAcp.ps1` | بازگردانی آخرین Backup ایجادشده توسط Repair. |

## Rollback

DataGrip را ببند و اجرا کن:

```powershell
powershell.exe -NoProfile -File .\scripts\Restore-DataGripCodexAcp.ps1
```

نسخه Repair‌شده با نام `.failed-*` نگه داشته می‌شود و آخرین `.backup-*` بازگردانی می‌شود.

## Troubleshooting خلاصه

### PowerShell اجرای Script را Block می‌کند

ابتدا Scriptها را Review کن و سپس فقط Mark فایل‌های همین Repository را بردار:

```powershell
Get-ChildItem .\scripts\*.ps1 | Unblock-File
```

Execution Policy کل سیستم را ضعیف نکن.

### پوشه ACP پیدا نشد

یک‌بار نصب Codex را داخل DataGrip شروع کن. اگر JetBrains System Directory سفارشی است:

```powershell
.\scripts\Repair-DataGripCodexAcp.ps1 `
  -AcpRoot "D:\JetBrainsSystem\DataGrip2026.2\acp-agents"
```

### npm داخلی پیدا نشد

دانلود Runtime داخلی کامل نشده است. نصب Codex را یک‌بار Trigger کن، صبر کن Runtime ساخته شود، DataGrip را ببند و Diagnostics را دوباره اجرا کن.

### `codex-acp.cmd` وجود دارد ولی `codex.exe` نیست

Script نسخه `@openai/codex` را تشخیص می‌دهد و Alias مخصوص Windows x64 را صریح نصب می‌کند. Windows Defender یا Antivirus Quarantine را بررسی کن.

### Access denied یا Directory in use

یک Process باقی‌مانده Node مسیر را Lock کرده است. DataGrip را ببند و Repair را با `-ForceCloseDataGrip` اجرا کن یا Windows را Restart کن.

راهنمای کامل‌تر در [docs/fa/troubleshooting.md](docs/fa/troubleshooting.md) قرار دارد.

## محدودیت‌ها

- این یک Community Workaround است و Patch رسمی JetBrains یا OpenAI نیست.
- روی سیستم‌های دیگر ممکن است علت خطا Proxy، Antivirus، Download ناقص یا ناسازگاری Plugin باشد.
- Pathها و Package Versionهای داخلی ممکن است در نسخه‌های بعدی DataGrip تغییر کنند.
- Script فایل Installed-Agent State را تغییر نمی‌دهد؛ Codex باید قبلاً در UI نصب یا ثبت شده باشد.

## منابع رسمی

- [JetBrains: Codex in AI Assistant](https://www.jetbrains.com/help/ai-assistant/codex-agent.html)
- [JetBrains: Agent Client Protocol](https://www.jetbrains.com/help/ai-assistant/acp.html)
- [JetBrains: Activate agents](https://www.jetbrains.com/help/ai-assistant/activate-agents.html)
- [ACP: codex-acp](https://github.com/agentclientprotocol/codex-acp)
- [npm: folders](https://docs.npmjs.com/files/folders.html/)
- [npm: npm prefix](https://docs.npmjs.com/cli/v11/commands/npm-prefix/)

## مشارکت

قبل از ثبت Issue:

1. Diagnostics را اجرا کن.
2. Username، Project Name، Token، Database URL و متن Chat را حذف کن.
3. نسخه‌های DataGrip، AI Assistant، Node، npm، ACP Adapter و Windows را بنویس.

راهنمای انتشار در GitHub: [docs/fa/publishing-to-github.md](docs/fa/publishing-to-github.md).

## سلب مسئولیت

این Repository وابسته، تأییدشده یا نگهداری‌شده توسط JetBrains، OpenAI، npm یا پروژه Agent Client Protocol نیست.

## License

MIT — فایل [LICENSE](LICENSE) را ببین.
