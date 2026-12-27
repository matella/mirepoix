# Mirepoix — Google Play Release Setup (`com.matella.mirepoix`)

Mirepoix uses the exact same automated GitHub Actions release pipeline (`release-android.yml`) as **Harmonia** and **CodeRoute BE**.

## 1. Create the App in Google Play Console
1. Create a new app in Play Console:
   - **App name:** `Mirepoix`
   - **Package ID:** `com.matella.mirepoix`
   - **Privacy Policy URL:** `https://matella.github.io/mirepoix/privacy-policy.html`
2. Grant your existing Google Play service account (`PLAY_STORE_SERVICE_ACCOUNT_JSON`) release access to `Mirepoix` in Play Console -> **Users and permissions**.

## 2. Generate Upload Keystore (Once)
```bash
keytool -genkey -v -keystore mirepoix-upload.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## 3. Add the 5 GitHub Actions Secrets on `matella/mirepoix`
Under **GitHub -> Settings -> Secrets and variables -> Actions**:
- `ANDROID_KEYSTORE_BASE64` — base64 of `mirepoix-upload.jks`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_PASSWORD`
- `ANDROID_KEY_ALIAS` (`upload`)
- `PLAY_STORE_SERVICE_ACCOUNT_JSON` — same service account JSON used for Harmonia & CodeRoute BE

## 4. Publish Any Release
1. Bump `version:` in `pubspec.yaml` (e.g. `1.0.4+5`).
2. Update `distribution/whatsnew/whatsnew-{en-US,fr-FR,nl-NL}` (<= 500 chars each).
3. Run **Actions -> Release Android App Bundle -> Run workflow** (or push tag `v1.0.4`).
   - Builds signed `.aab` with live `APP_VERSION` & `APP_BUILD` baked in, verifies `jarsigner`, and auto-publishes to **Internal testing** (with automatic draft fallback on first release).
