#!/usr/bin/env bash
#
# Sube el IPA generado a App Store Connect / TestFlight
# Requiere variable APP_STORE_CONNECT_API_KEY_ID y _ISSUER_ID en tu shell,
# o usa App-Specific Password (más simple para empezar).
#
# Uso: ./scripts/upload.sh
#
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IPA_PATH="$(find "$PROJECT_ROOT/build_output/export" -name "*.ipa" | head -1)"

if [[ -z "$IPA_PATH" ]]; then
  echo "❌ No hay IPA. Corre primero: ./scripts/archive.sh"
  exit 1
fi

echo "📤 Subiendo $IPA_PATH a App Store Connect…"
echo ""
echo "Si no has configurado credenciales, usa la opción GUI:"
echo "   1. Abre la app 'Transporter' (descarga gratis del App Store si no la tienes)"
echo "   2. Login con tu Apple ID ducode@outlook.com"
echo "   3. Arrastra el IPA a Transporter"
echo "   4. Click 'Deliver'"
echo ""
echo "Para CLI con app-specific password (después de generar uno):"
echo "   xcrun altool --upload-app -f \"$IPA_PATH\" -t ios -u ducode@outlook.com -p \"<APP_PASSWORD>\""
