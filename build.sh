
#!/bin/bash
set -e

echo "Installing Flutter SDK..."

# Download Flutter release information
curl -fsSL \
  https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json \
  -o /tmp/flutter_releases.json

# Get the correct stable release archive using its hash
FLUTTER_ARCHIVE=$(python3 - <<'PY'
import json

with open("/tmp/flutter_releases.json", "r") as f:
    data = json.load(f)

stable_hash = data["current_release"]["stable"]

release = next(
    (r for r in data["releases"] if r.get("hash") == stable_hash),
    None
)

if release is None:
    raise SystemExit("Could not find Flutter stable release")

print(release["archive"])
PY
)

echo "Flutter archive: $FLUTTER_ARCHIVE"

# Download Flutter SDK
curl -fL \
  "https://storage.googleapis.com/flutter_infra_release/releases/$FLUTTER_ARCHIVE" \
  -o /tmp/flutter.tar.xz

# Extract Flutter SDK
tar -xf /tmp/flutter.tar.xz -C "$HOME"

export PATH="$HOME/flutter/bin:$PATH"

flutter --version

# Enable Flutter Web
flutter config --enable-web

# Install dependencies
echo "Getting Flutter packages..."
flutter pub get

# Build website
echo "Building Flutter web..."
flutter build web --release

echo "Flutter web build completed!"
