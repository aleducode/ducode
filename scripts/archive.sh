#!/usr/bin/env bash
#
# Archive y export para TestFlight / App Store
# Genera un IPA listo para subir vía Transporter o `altool`.
#
# Uso: ./scripts/archive.sh
#
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

PROJECT="DucodeApp.xcodeproj"
SCHEME="DucodeApp"
TEAM_ID="9WJGR2VP8X"
ARCHIVE_PATH="$PROJECT_ROOT/build_output/DucodeApp.xcarchive"
EXPORT_PATH="$PROJECT_ROOT/build_output/export"
EXPORT_OPTIONS="$PROJECT_ROOT/build_output/ExportOptions.plist"

echo "🔧 Regenerando proyecto con XcodeGen…"
xcodegen generate >/dev/null

echo "🧹 Limpiando builds anteriores…"
rm -rf "$ARCHIVE_PATH" "$EXPORT_PATH"
mkdir -p "$PROJECT_ROOT/build_output"

echo "📦 Generando archive (Release)…"
xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -archivePath "$ARCHIVE_PATH" \
  -destination "generic/platform=iOS" \
  -allowProvisioningUpdates \
  | xcbeautify 2>/dev/null || xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -archivePath "$ARCHIVE_PATH" \
  -destination "generic/platform=iOS" \
  -allowProvisioningUpdates

echo "📝 Generando ExportOptions.plist…"
cat > "$EXPORT_OPTIONS" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>app-store-connect</string>
    <key>teamID</key>
    <string>$TEAM_ID</string>
    <key>uploadSymbols</key>
    <true/>
    <key>uploadBitcode</key>
    <false/>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>destination</key>
    <string>export</string>
</dict>
</plist>
EOF

echo "🚀 Exportando IPA…"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_PATH" \
  -exportOptionsPlist "$EXPORT_OPTIONS" \
  -allowProvisioningUpdates

IPA_PATH="$(find "$EXPORT_PATH" -name "*.ipa" | head -1)"

if [[ -z "$IPA_PATH" ]]; then
  echo "❌ No se generó el IPA. Revisa los logs arriba."
  exit 1
fi

echo ""
echo "✅ IPA generado:"
echo "   $IPA_PATH"
echo ""
echo "Próximos pasos:"
echo "  Opción A (GUI): abre Transporter → arrastra el IPA → Deliver"
echo "  Opción B (CLI): ./scripts/upload.sh"
echo ""
