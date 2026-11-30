
#!/bin/bash
set -e

echo "Installing Flutter SDK..."

RELEASE=$(curl -fsSL https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); v=d["current_release"]["stable"]; print(next(r["archive"] for r in d["releases"] if r["version"]==v and r["channel"]=="stable"))')

curl -fL "https://storage.googleapis.com/flutter_infra_release/releases/$RELEASE" -o /tmp/flutter.tar.xz

tar -xf /tmp/flutter.tar.xz -C "$HOME"

export PATH="$HOME/flutter/bin:$PATH"

flutter config --enable-web

echo "Getting Flutter packages..."
flutter pub get

echo "Building Flutter web..."
flutter build web --release

echo "Flutter web build completed!"
