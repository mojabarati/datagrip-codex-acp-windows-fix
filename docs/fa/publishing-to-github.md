# انتشار پروژه در GitHub

این سند تنظیمات و مراحل انتشار Repository را توضیح می‌دهد.

## تنظیمات پیشنهادی

- نام Repository: `datagrip-codex-acp-windows-fix`
- Visibility: Public
- Default branch: `main`
- Issues: فعال

## Push کردن

```powershell
git init
git add .
git commit -m "Publish DataGrip Codex ACP Windows fix"
git branch -M main
git remote add origin https://github.com/mojabarati/datagrip-codex-acp-windows-fix.git
git push -u origin main
```

## Release اولیه

Tag پیشنهادی: `v1.0.0`

از انتشار ACP Log خام، Credential، Token، Database URL و اطلاعات شخصی خودداری کن.
