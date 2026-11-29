# Sourced by build.sh and test.sh.
# Pick an SDK this swiftc can actually read. Command Line Tools sometimes ship a newer SDK
# than the compiler (e.g. a beta SDK); fall back to older installed SDKs in that case.
if [ -z "${SDKROOT:-}" ]; then
  default_sdk="$(xcrun --sdk macosx --show-sdk-path)"
  for sdk in "$default_sdk" $(ls -d "$(dirname "$default_sdk")"/MacOSX[0-9]*.sdk 2>/dev/null | sort -rV); do
    if echo 'import AppKit' | swiftc -sdk "$sdk" -typecheck - >/dev/null 2>&1; then
      SDKROOT="$sdk"; break
    fi
  done
  [ -n "${SDKROOT:-}" ] || { echo "No macOS SDK works with $(swiftc --version 2>&1 | head -1)"; exit 1; }
fi
export SDKROOT
