
#!/bin/bash
set -Eeuo pipefail

echo "========================================"
echo "FLUTTER WEB BUILD - VERCEL"
echo "========================================"

# ========================================
# 1. INSTALL FLUTTER SDK
# ========================================

echo "Installing Flutter SDK..."

FLUTTER_RELEASES_URL="https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json"
FLUTTER_RELEASES_FILE="/tmp/flutter_releases.json"
FLUTTER_ARCHIVE_FILE="/tmp/flutter.tar.xz"
FLUTTER_DIR="/vercel/flutter"

# Download release information
curl -fsSL "$FLUTTER_RELEASES_URL" -o "$FLUTTER_RELEASES_FILE"

# Find current stable release
FLUTTER_ARCHIVE=$(python3 - <<'PY'
import json

with open("/tmp/flutter_releases.json", "r") as f:
    data = json.load(f)

stable_hash = data["current_release"]["stable"]

release = next(
    (
        item for item in data["releases"]
        if item.get("hash") == stable_hash
    ),
    None
)

if release is None:
    raise SystemExit("ERROR: Flutter stable release not found")

print(release["archive"])
PY
)

echo "Flutter archive: $FLUTTER_ARCHIVE"

# Download Flutter SDK
curl -fL \
    "https://storage.googleapis.com/flutter_infra_release/releases/$FLUTTER_ARCHIVE" \
    -o "$FLUTTER_ARCHIVE_FILE"

# Extract Flutter SDK
mkdir -p /vercel

tar -xf "$FLUTTER_ARCHIVE_FILE" -C /vercel

# Flutter archive extracts to /vercel/flutter
if [ ! -d "$FLUTTER_DIR" ]; then
    echo "ERROR: Flutter SDK directory not found: $FLUTTER_DIR"
    exit 1
fi

# ========================================
# 2. FIX GIT SAFE DIRECTORY
# ========================================

echo "Configuring Git safe directory..."

# Mark Flutter SDK repository as safe
git config --system --add safe.directory "$FLUTTER_DIR" || true
git config --global --add safe.directory "$FLUTTER_DIR" || true

# Pass safe.directory to Git processes launched by Flutter
export GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0=safe.directory
export GIT_CONFIG_VALUE_0="$FLUTTER_DIR"

# Add Flutter to PATH
export PATH="$FLUTTER_DIR/bin:$PATH"

# Verify Git repository
git -c safe.directory="$FLUTTER_DIR" \
    -C "$FLUTTER_DIR" rev-parse --is-inside-work-tree

# ========================================
# 3. FLUTTER CONFIGURATION
# ========================================

echo "Checking Flutter SDK..."

flutter --version

echo "Enabling Flutter Web..."
flutter config --enable-web

# ========================================
# 4. GET DEPENDENCIES
# ========================================

echo "Getting Flutter packages..."

flutter pub get

# ========================================
# 5. BUILD FLUTTER WEB
# ========================================

echo "Building Flutter Web..."

flutter build web --release

# ========================================
# 6. VERIFY OUTPUT
# ========================================

if [ ! -f "build/web/index.html" ]; then
    echo "ERROR: Flutter Web build output not found!"
    echo "Expected file: build/web/index.html"
    exit 1
fi

echo "========================================"
echo "FLUTTER WEB BUILD COMPLETED!"
echo "Output directory: build/web"
echo "========================================"
