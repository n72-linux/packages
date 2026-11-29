#!/bin/sh
# SPDX-License-Identifier: MIT
# Add one or more .apk files to v3.24/armhf, verify no proprietary firmware or
# non-commercial cores are present, remove older versions of the same package,
# and rebuild the signed APKINDEX.tar.gz.
set -eu

REPO_DIR=$(cd "$(dirname "$0")/.." && pwd)
ARCH_DIR="$REPO_DIR/v3.24/armhf"
KEY=${N72_APK_KEY:-"$REPO_DIR/../local/n72-apk-key.rsa"}
PUB=${N72_APK_PUB:-"$REPO_DIR/keys/n72-linux.rsa.pub"}

[ $# -ge 1 ] || { echo "usage: $0 PATH/TO/pkg.apk ..." >&2; exit 1; }
[ -f "$KEY" ] || { echo "missing signing key: $KEY" >&2; exit 1; }
[ -f "$PUB" ] || { echo "missing public key: $PUB" >&2; exit 1; }
command -v apk >/dev/null || { echo "apk tool required (run in n72-alpine container)" >&2; exit 1; }

mkdir -p "$ARCH_DIR"
ln -sfn armhf "$REPO_DIR/v3.24/noarch"

KEYTMP=$(mktemp -d)
trap 'rm -rf "$KEYTMP"' EXIT
cp "$PUB" "$KEYTMP/"

for pkg in "$@"; do
    base=$(basename "$pkg")
    case "$base" in
    *firmware*|*ios-dump*)
        echo "REFUSED: proprietary package $base cannot be published" >&2
        exit 1 ;;
    esac
    manifest=$(apk manifest --keys-dir "$KEYTMP" --repositories-file /dev/null "$pkg" 2>/dev/null || true)
    if [ -n "$manifest" ]; then
        if printf '%s\n' "$manifest" | grep -qE '(^|[[:space:]])\.?/?(lib/firmware/|.*(snes9x|picodrive|mame2003))'; then
            echo "REFUSED: forbidden payload in $base" >&2
            exit 1
        fi
    elif tar -tzf "$pkg" 2>/dev/null | grep -qE '^lib/firmware/|snes9x|picodrive|mame2003'; then
        echo "REFUSED: forbidden payload in $base" >&2
        exit 1
    fi
    name=$(tar -xOf "$pkg" .PKGINFO 2>/dev/null | awk -F' = ' '$1=="pkgname"{print $2; exit}' || true)
    if [ -z "$name" ]; then
        name=$(apk adbdump "$pkg" 2>/dev/null | awk '/^info:/{in_info=1; next} in_info && /^[^ ]/{in_info=0} in_info && /^  name:/{print $2; exit}' || true)
    fi
    [ -n "$name" ] || { echo "invalid apk (no pkgname): $pkg" >&2; exit 1; }
    rm -f "$ARCH_DIR/$name"-[0-9]*.apk
    cp -f "$pkg" "$ARCH_DIR/$base"
    echo "added $base"
done

rm -f "$ARCH_DIR/APKINDEX.tar.gz"
if ls "$ARCH_DIR"/*.apk >/dev/null 2>&1; then
    (cd "$ARCH_DIR" && apk mkndx --keys-dir "$KEYTMP" --sign-key "$KEY" -d "n72-linux v3.24" -o APKINDEX.tar.gz ./*.apk)
fi
ls -la "$ARCH_DIR"
