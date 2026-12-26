#!/bin/bash
# Compila Madriguera en este Mac. Solo necesita las herramientas de Apple: xcode-select --install
#   ./compilar.sh            compila y deja entrega/Madriguera.zip
#   ./compilar.sh pruebas    corre las pruebas de la lógica
#   ./compilar.sh instalar   compila, instala en Aplicaciones y abre la app
set -euo pipefail
R="$(cd "$(dirname "$0")" && pwd)"
F="$R/Sources"
ID=co.myzima.madriguera
MODO="${1:-compilar}"
case "$MODO" in compilar|pruebas|instalar) ;; *) echo "Uso: ./compilar.sh [pruebas|instalar]"; exit 2 ;; esac
xcrun --find swiftc >/dev/null 2>&1 || { echo "Faltan las herramientas de Apple. Corre: xcode-select --install"; exit 1; }

compila() {      # $1 = programa (Madriguera o pruebas)
  local D="$R/build/$1" OPC
  mkdir -p "$D/mc"
  OPC=(-swift-version 5 -O -target "$(uname -m)-apple-macosx13.0" -module-cache-path "$D/mc")
  xcrun swiftc "${OPC[@]}" -wmo -enable-testing -parse-as-library -emit-library -static -emit-module \
    -module-name MadrigueraCore "$F"/MadrigueraCore/*.swift -o "$D/libMadrigueraCore.a" -emit-module-path "$D/MadrigueraCore.swiftmodule"
  xcrun swiftc "${OPC[@]}" -wmo -module-name "$1" -I "$D" -L "$D" -lMadrigueraCore "$F/$1"/*.swift -o "$D/$1"
}

if [ "$MODO" = pruebas ]; then compila pruebas; exec "$R/build/pruebas/pruebas"; fi

compila Madriguera & A=$!; compila aviso & B=$!; wait $A; wait $B
# Se arma y se firma fuera del proyecto: en Documentos o Escritorio, iCloud agrega etiquetas que codesign rechaza.
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
APP="$TMP/Madriguera.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$R/entrega"
cp "$R/build/Madriguera/Madriguera" "$APP/Contents/MacOS/Madriguera"
cp "$R/recursos/Info.plist" "$APP/Contents/Info.plist"
[ ! -f "$R/recursos/Madriguera.icns" ] || cp "$R/recursos/Madriguera.icns" "$APP/Contents/Resources/"
cp -R "$R/recursos/animal" "$R/conectar.py" "$APP/Contents/Resources/"
cp "$R/build/aviso/aviso" "$APP/Contents/MacOS/aviso"
xattr -cr "$APP"
codesign --force --options runtime -s - --identifier "$ID.aviso" "$APP/Contents/MacOS/aviso"
codesign --force --options runtime --entitlements "$R/recursos/permisos.plist" -s - --identifier "$ID" "$APP"
codesign --verify --strict "$APP"
ditto -c -k --keepParent "$APP" "$R/entrega/Madriguera.zip"
echo "Lista: $R/entrega/Madriguera.zip"

if [ "$MODO" = instalar ]; then
  DESTINO="${DESTINO:-/Applications}/Madriguera.app"
  pkill -f "^$DESTINO/Contents/MacOS/Madriguera" || true      # solo la copia que se va a reemplazar
  if [ -e "$DESTINO" ]; then
    rm -rf "$DESTINO"
  fi
  ditto "$APP" "$DESTINO"
  codesign --verify --strict "$DESTINO"
  [ -n "${SIN_ABRIR:-}" ] || open "$DESTINO"
  echo "Instalada: $DESTINO"
fi
