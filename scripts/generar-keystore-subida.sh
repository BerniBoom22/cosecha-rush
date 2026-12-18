#!/usr/bin/env bash
# Genera TU clave de subida (upload key) de Google Play para Cosecha Rush (es.bernatcloud.cosecharush).
#
# IMPORTANTE:
# - Ejecuta este script TU, en tu maquina. La clave y su contrasena son tuyas:
#   no las subas al repo, no las pegues en chats y no las compartas.
# - Haz copia de seguridad del .keystore y de la contrasena en al menos dos
#   sitios (p. ej. gestor de contrasenas + disco externo/NAS cifrado). Si la
#   pierdes, Google puede resetear la clave de subida, pero es un tramite lento.
# - Con Play App Signing, esta es la clave de SUBIDA; Google guarda la clave
#   de firma final. Aun asi, tratala como un secreto.
# - Cuando keytool pregunte la contrasena de la clave (key password), pulsa
#   Enter para reutilizar la del almacen: la plantilla Gradle de Godot usa la
#   misma contrasena para almacen y clave.
#
# Uso:
#   ./scripts/generar-keystore-subida.sh [ruta-keystore] [alias]
# Por defecto: ~/keystores/cosecha-rush-upload.keystore  alias: upload
#
# Despues, exportar el AAB firmado en local (Godot 4.8, preset "Android"):
#   export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/keystores/cosecha-rush-upload.keystore"
#   export GODOT_ANDROID_KEYSTORE_RELEASE_USER="upload"
#   read -rsp 'Contrasena del keystore: ' GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD; echo
#   export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
#   mkdir -p build/android
#   godot --headless --export-release "Android" build/android/cosecha-rush.aab
#
# Para el workflow de GitHub (.github/workflows/build-android.yml) crea estos
# secretos en Settings -> Secrets and variables -> Actions (nunca en el repo):
#   ANDROID_KEYSTORE_BASE64    salida de: base64 -w0 ~/keystores/cosecha-rush-upload.keystore
#   ANDROID_KEYSTORE_ALIAS     upload
#   ANDROID_KEYSTORE_PASSWORD  la contrasena que elijas aqui
set -euo pipefail

KEYSTORE="${1:-$HOME/keystores/cosecha-rush-upload.keystore}"
ALIAS="${2:-upload}"

if [ -e "$KEYSTORE" ]; then
  echo "ERROR: ya existe $KEYSTORE; no lo sobrescribo." >&2
  echo "Si es tu clave de subida, conservala. Si quieres otra, pasa otra ruta." >&2
  exit 1
fi

KEYTOOL=""
if [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/keytool" ]; then
  KEYTOOL="$JAVA_HOME/bin/keytool"
elif command -v keytool >/dev/null 2>&1; then
  KEYTOOL="$(command -v keytool)"
else
  echo "ERROR: no encuentro keytool. Instala un JDK 17 (Temurin) y/o define JAVA_HOME." >&2
  exit 1
fi

mkdir -p "$(dirname "$KEYSTORE")"

# RSA 2048, validez 10000 dias (~27 anos, requisito de Play: hasta despues de 2033).
# keytool pedira la contrasena y tus datos (nombre/organizacion); no se guarda
# ninguna contrasena en este script ni en ningun archivo del proyecto.
"$KEYTOOL" -genkeypair -v \
  -keystore "$KEYSTORE" \
  -alias "$ALIAS" \
  -keyalg RSA -keysize 2048 \
  -validity 10000 \
  -storetype PKCS12

chmod 600 "$KEYSTORE"
echo
echo "Clave de subida creada en: $KEYSTORE (alias: $ALIAS)"
echo "AHORA: copia de seguridad del archivo + contrasena en tu gestor de contrasenas"
echo "y en un segundo sitio. No subas el .keystore al repositorio (esta en .gitignore)."
