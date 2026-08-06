# تحلیل علت اصلی

## خلاصه

پیام DataGrip خرابی ACP Runtime را مطرح می‌کرد، اما Log بررسی‌شده نشان داد Runtime داخلی سالم است. Failure در مرحله بعدی، یعنی نصب Package و مدیریت Staging رخ می‌داد.

## توالی مشاهده‌شده

1. DataGrip توزیع Registry مبتنی بر `npx` را برای Codex انتخاب کرد.
2. Node.js داخلی دانلود شد.
3. Validation مربوط به `npx --version` موفق بود.
4. نصب `@agentclientprotocol/codex-acp` شروع شد.
5. تقریباً پنج دقیقه بعد، DataGrip تلاش کرد Staging Directory را پاک کند.
6. Windows اعلام کرد Directory توسط Process دیگری در حال استفاده است.
7. DataGrip خطای Start Configuration را نمایش داد.
8. Process inspection نشان داد `node.exe` داخلی هنوز npm install را اجرا می‌کند.
9. npm probe نشان داد Local Prefix به `%USERPROFILE%` resolve می‌شود.
10. Launcher در `%USERPROFILE%\node_modules\.bin` ساخته شده بود، نه در مسیر مورد انتظار DataGrip.

## علت انتخاب مسیر اشتباه توسط npm

npm برای Local Install نزدیک‌ترین Parent دارای `package.json` یا `node_modules` را به‌عنوان Prefix استفاده می‌کند. بنابراین وجود npm project در Home Directory می‌تواند باعث شود Command اجراشده در یک پوشه زیرمجموعه نیز Home Directory را به‌عنوان Root انتخاب کند.

این رفتار npm معتبر است، اما با انتظار Installer داخلی DataGrip تضاد داشت.

## راهکار

Repair موفق این مراحل را انجام داد:

1. بستن DataGrip؛
2. توقف فقط Processهای ACP؛
3. نگهداری Staging و Installation قبلی؛
4. ساخت Package Root ایزوله؛
5. اجرای npm داخلی DataGrip با `--prefix` صریح؛
6. نصب ACP Adapter؛
7. Validation فایل `codex-acp.cmd`؛
8. Validation یا نصب صریح Binary مخصوص Windows؛
9. اجرای Version Check؛
10. انتقال نصب سالم به Final Path.

این نتیجه برای Incident بررسی‌شده قطعی است، اما به معنی یکسان بودن علت همه خطاهای مشابه نیست.
