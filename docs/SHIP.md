# Shipping Coven

## Prerequisites

- macOS 26.0 Tahoe or later
- Xcode 26+ with Swift 6 toolchain
- Apple Developer ID (for signed distribution)

## Build for Release

```bash
cd /path/to/coven
xcodegen generate
xcodebuild -scheme Coven -configuration Release archive \
  -archivePath dist/Coven.xcarchive
```

## Code Sign & Notarize (requires Apple Developer ID)

### 1. Export the archive

Create `ExportOptions.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>teamID</key>
    <string>YOUR_TEAM_ID</string>
    <key>signingStyle</key>
    <string>automatic</string>
</dict>
</plist>
```

```bash
xcodebuild -exportArchive \
  -archivePath dist/Coven.xcarchive \
  -exportOptionsPlist ExportOptions.plist \
  -exportPath dist/export
```

### 2. Notarize

```bash
xcrun notarytool submit dist/export/Coven.app \
  --apple-id your@apple.id \
  --team-id YOUR_TEAM_ID \
  --password @keychain:AC_PASSWORD \
  --wait
```

### 3. Staple

```bash
xcrun stapler staple dist/export/Coven.app
```

### 4. Create DMG

```bash
# Install create-dmg if needed: brew install create-dmg
create-dmg \
  --volname "Coven" \
  --window-pos 200 120 \
  --window-size 600 400 \
  --icon-size 100 \
  --icon "Coven.app" 175 190 \
  --app-drop-link 425 190 \
  --hide-extension "Coven.app" \
  "dist/Coven-1.0.0.dmg" \
  "dist/export/"
```

## Unsigned Build (for testing without Developer ID)

Build the app without signing:

```bash
xcodegen generate
xcodebuild -scheme Coven -configuration Release \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=NO \
  build

# The app will be at:
# ~/Library/Developer/Xcode/DerivedData/Coven-*/Build/Products/Release/Coven.app
```

Copy to `dist/`:

```bash
mkdir -p dist
cp -R ~/Library/Developer/Xcode/DerivedData/Coven-*/Build/Products/Release/Coven.app dist/
```

### Distributing unsigned builds

Testers will see a Gatekeeper warning. To bypass:

```bash
xattr -dr com.apple.quarantine /path/to/Coven.app
```

Or: System Settings > Privacy & Security > "Open Anyway" after the first blocked launch attempt.

**Do not paper over this warning in documentation.** Unsigned builds are for internal testing only. Ship signed + notarized builds to end users.

## Version Bumping

Update in `project.yml`:

```yaml
MARKETING_VERSION: "1.0.0"
CURRENT_PROJECT_VERSION: "1"
```

Then regenerate: `xcodegen generate`.
