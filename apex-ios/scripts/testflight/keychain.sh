#!/usr/bin/env bash
# The one Apple Development certificate kept for CI, in a keychain of its own for the TestFlight upload job
# (/.github/workflows/ios-testflight.yml; docs/areas/testflight.md). Ben, 2026-12-10, option 1.
#   keychain.sh import   reads APPLE_DEV_CERT_P12 (the .p12, base64), APPLE_DEV_CERT_PASSWORD and KEYCHAIN_PATH:
#                        makes the keychain with a random password, imports the certificate and its private key for
#                        codesign, and puts the keychain first in the search list
#   keychain.sh delete   reads KEYCHAIN_PATH: deletes the keychain, if there is one
# Nothing it reads is printed. The .p12 is decoded into a file beside the keychain and removed at once. APEX_SECURITY
# is a seam for the bats tests.
set -euo pipefail
security="${APEX_SECURITY:-security}"

fail() {
	echo "error: $*" >&2
	exit 2
}

[ -n "${KEYCHAIN_PATH:-}" ] || fail "not set: KEYCHAIN_PATH"

case "${1:-}" in
import)
	missing=""
	for name in APPLE_DEV_CERT_P12 APPLE_DEV_CERT_PASSWORD; do
		[ -n "${!name:-}" ] || missing="$missing $name"
	done
	[ -z "$missing" ] || fail "not set:$missing"
	umask 077
	p12="$KEYCHAIN_PATH.p12"
	trap 'rm -f "$p12"' EXIT
	# macOS's base64 decodes what isn't base64 without a word, so the text is checked first.
	[[ "$APPLE_DEV_CERT_P12" =~ ^[A-Za-z0-9+/=[:space:]]+$ ]] || fail "APPLE_DEV_CERT_P12 isn't base64"
	printf '%s' "$APPLE_DEV_CERT_P12" | base64 --decode >"$p12"
	[ -s "$p12" ] || fail "APPLE_DEV_CERT_P12 decodes to nothing"
	password="$(openssl rand -hex 24)"
	"$security" create-keychain -p "$password" "$KEYCHAIN_PATH"
	"$security" set-keychain-settings -lut 21600 "$KEYCHAIN_PATH"
	"$security" unlock-keychain -p "$password" "$KEYCHAIN_PATH"
	"$security" import "$p12" -P "$APPLE_DEV_CERT_PASSWORD" -A -t cert -f pkcs12 -k "$KEYCHAIN_PATH" >/dev/null
	"$security" set-key-partition-list -S apple-tool:,apple: -k "$password" "$KEYCHAIN_PATH" >/dev/null
	"$security" list-keychains -d user -s "$KEYCHAIN_PATH"
	echo "Imported the CI signing certificate into $KEYCHAIN_PATH"
	;;
delete)
	[ ! -e "$KEYCHAIN_PATH" ] || "$security" delete-keychain "$KEYCHAIN_PATH"
	;;
*)
	fail "usage: keychain.sh import|delete"
	;;
esac
