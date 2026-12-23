#!/bin/bash
# Baja la librería idevice (MIT, Jackson Coxson) ya compilada por su autor. Si no es exactamente la que revisé, no se usa.
set -euo pipefail
cd "$(dirname "$0")"; [ -d IDevice.xcframework ] && exit 0
V=0.1.68; S=c9eccdd1942de756d746a2569d93302774ab0eff1cff314ec8118f768b3d8dc7
for i in 1 2 3; do curl -fsSL --retry 3 -o /tmp/idevice.zip "https://github.com/jkcoxson/idevice/releases/download/v$V/idevice-xcframework-v$V.zip" && break; sleep 5; done
echo "$S  /tmp/idevice.zip" | shasum -a 256 -c -
rm -rf /tmp/idevice && mkdir /tmp/idevice && unzip -qo /tmp/idevice.zip -d /tmp/idevice && mv /tmp/idevice/swift/IDevice.xcframework . && rm -rf /tmp/idevice /tmp/idevice.zip
