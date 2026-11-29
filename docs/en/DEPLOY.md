# Deployment Guide

## Prerequisites

- Flutter 3.44.9 or later
- Dart 3.12.2+
- A 1Panel server with API access enabled, or a DPanel panel that accepts account login

## Developer Standards

- Authoritative standards: `AGENTS.md` (hard rules) and `CLAUDE.md` (process/details).
- Pre-commit baseline: `flutter analyze` and `dart run test/scripts/test_runner.dart unit`; run `integration` and `ui` when changes touch API/network or UI.

## Native UI Adaptation and Hard Gates

- Native UI adaptation workflow and module adaptation workflow: `AGENTS.md` § 模块适配与原生UI工作流
- Cross-platform governance baseline: `docs/development/cross_platform_ui_governance.md`

Required hard gates (any failure must block progression):

```bash
flutter analyze
dart run test/scripts/test_runner.dart unit
dart run test/scripts/test_runner.dart integration   # when API/network/data-write changes are included
dart run test/scripts/test_runner.dart ui            # when UI changes are included
dotnet build windows/runner/native_host/OnePanelNativeHost/OnePanelNativeHost.csproj -c Debug   # for Windows native UI track changes
```

For Apple native UI track changes, run in macOS/CI:

```bash
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Debug -sdk iphonesimulator build
xcodebuild -workspace macos/Runner.xcworkspace -scheme Runner -configuration Debug build
```

Note: the Web track uses Flutter Web + MDUI3; the native UI adaptation workflow does not cover Web.

## Authentication Setup

The client selects an authentication method based on the panel type.

### 1Panel

1Panel API uses **API Key + Timestamp** signing:

```
Token = HMAC-SHA256(API-Key, "1panel:" + UnixTimestamp)
```

**Required Headers:**
- `1Panel-Token`: HMAC-SHA256 signature
- `1Panel-Timestamp`: Current Unix timestamp (seconds)

### DPanel

DPanel uses account login:
- Username and password
- Optional safety entrance and TOTP verification
- Later requests use `X-DPanel-Authorization: Bearer <accessToken>`

## Environment Configuration

1. Copy the example environment file:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` and configure your settings:
   ```bash
   # Server Configuration
   PANEL_BASE_URL=http://your-panel-server:port
   API_VERSION=v2

   # Authentication (API Key only, no username/password)
   PANEL_API_KEY=your_api_key_here

   # Get API Key from: 1Panel Panel → Settings → API Interface
   ```

3. **Important**: Never commit `.env` to version control!

## Build for Production

### Android

```bash
# Build APK
flutter build apk --release

# Build App Bundle (for Google Play)
flutter build appbundle --release
```

Output locations:
- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

### iOS

```bash
# Build for App Store
flutter build ios --release

# Or build IPA
flutter build ipa --release
```

### Web

```bash
flutter build web --release
```

Output location: `build/web/`

## Deployment Checklist

- [ ] API key configured correctly
- [ ] Server URL is accessible
- [ ] SSL certificate valid (for HTTPS)
- [ ] Time synchronization enabled (NTP)
- [ ] Test authentication before deployment

## API Key Authentication

### How to Get API Key & Configure API Access

1. Login to your 1Panel Web dashboard.
2. Go to **Settings** -> **API Interface**.
3. Toggle the API to **Enable** and copy the **API Key**.
4. **Important: Configure IP Whitelist**. Under the allowed IPs section, you must add the IP address of the device running the client. If the client runs on a mobile device with a dynamic IP, add `0.0.0.0/0` to allow all IP addresses.

### Token Generation

```dart
import 'package:crypto/crypto.dart';
import 'dart:convert';

String generateToken(String apiKey, int timestamp) {
  final data = '1panel$apiKey$timestamp';
  final bytes = utf8.encode(data);
  final digest = md5.convert(bytes);
  return digest.toString();
}
```

### Request Headers

```dart
final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
final token = generateToken(apiKey, timestamp);

final headers = {
  '1Panel-Token': token,
  '1Panel-Timestamp': timestamp.toString(),
  'Content-Type': 'application/json',
};
```

## Troubleshooting

### Common Issues

1. **401 Unauthorized**: Check API key and timestamp synchronization
2. **Connection refused**: Verify server URL and network connectivity
3. **SSL certificate error**: Check certificate validity or use HTTP for testing

### Time Synchronization

Ensure your device and server are time-synchronized using NTP.

```bash
# Linux - Enable NTP
sudo timedatectl set-ntp true
```

---

*Last updated: 2026-03-30*
