#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
SDK=/usr/lib/android-sdk
PLATFORM="$SDK/platforms/android-23"
BUILD_TOOLS="$SDK/build-tools/29.0.3"
KEYSTORE="$ROOT/signing-debug.keystore"

rm -rf build gen classes
mkdir -p build gen classes

"$BUILD_TOOLS/aapt" package -f -m -J gen -M AndroidManifest.xml -S res -I "$PLATFORM/android.jar"
ecj -source 7 -target 7 \
  -proc:none \
  -classpath "$PLATFORM/android.jar" \
  -d classes \
  java/com/tataplay/aim/MainActivity.java \
  gen/com/tataplay/aim/R.java

java -cp /usr/share/java/com.android.tools.build.builder.jar:/usr/share/java/guava.jar \
  com.android.dx.command.Main --dex --output=build/classes.dex classes

"$BUILD_TOOLS/aapt" package -f \
  -M AndroidManifest.xml \
  -S res \
  -I "$PLATFORM/android.jar" \
  -A assets \
  -F build/unsigned.apk
(cd build && "$BUILD_TOOLS/aapt" add unsigned.apk classes.dex >/dev/null)
"$BUILD_TOOLS/zipalign" -f 4 build/unsigned.apk build/aligned.apk

if [ ! -f "$KEYSTORE" ]; then
  keytool -genkeypair -v -keystore "$KEYSTORE" \
    -storepass android -keypass android -alias androiddebugkey \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=8 Ball Aim, OU=Mobile, O=Tataplay, C=US" >/dev/null 2>&1
fi
"$BUILD_TOOLS/apksigner" sign \
  --ks "$KEYSTORE" --ks-pass pass:android --key-pass pass:android \
  --out build/8-ball-aim.apk build/aligned.apk
cp build/8-ball-aim.apk build/8-ball-aim-v1.1.apk

"$BUILD_TOOLS/aapt" dump badging build/8-ball-aim.apk | head -5
