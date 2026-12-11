#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# scripts/testflight/keychain.sh: the CI signing certificate into a keychain of its own, and out again. `security` is
# a stub that logs its arguments: nothing here touches a real keychain. Every `[[ ]]` ends in `|| false`: on macOS's
# bash 3.2 a failing `[[ ]]` that is not a test's last command does not fail the test.

SCRIPT="$BATS_TEST_DIRNAME/../keychain.sh"

setup() {
  export TMPDIR="$BATS_TEST_TMPDIR"
  cat >"$BATS_TEST_TMPDIR/security" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$BATS_TEST_TMPDIR/calls"
case "$1" in
create-keychain) touch "${*: -1}" ;;
import) cp "$2" "$BATS_TEST_TMPDIR/imported.p12" ;;
esac
STUB
  chmod +x "$BATS_TEST_TMPDIR/security"
  export APEX_SECURITY="$BATS_TEST_TMPDIR/security" KEYCHAIN_PATH="$BATS_TEST_TMPDIR/signing.keychain-db"
  export APPLE_DEV_CERT_P12="$(printf 'P12BYTES' | base64)" APPLE_DEV_CERT_PASSWORD=CERTPASSWORD
}

@test "imports the certificate into its own keychain, first in the search list, and prints no secret" {
  run -0 "$SCRIPT" import
  [[ "$output" != *CERTPASSWORD* && "$output" != *P12BYTES* && "$output" != *"$APPLE_DEV_CERT_P12"* ]] || false
  [ "$(cat "$BATS_TEST_TMPDIR/imported.p12")" = P12BYTES ]
  [ ! -e "$KEYCHAIN_PATH.p12" ] # the decoded .p12 is gone
  calls="$(cat "$BATS_TEST_TMPDIR/calls")"
  [[ "$calls" == *"create-keychain -p "*" $KEYCHAIN_PATH"* ]] || false
  [[ "$calls" == *"import $KEYCHAIN_PATH.p12 -P CERTPASSWORD -A -t cert -f pkcs12 -k $KEYCHAIN_PATH"* ]] || false
  [[ "$calls" == *"set-key-partition-list -S apple-tool:,apple: -k "*" $KEYCHAIN_PATH"* ]] || false
  [[ "$calls" == *"list-keychains -d user -s $KEYCHAIN_PATH"* ]] || false
}

@test "each run's keychain has a password of its own" {
  run -0 "$SCRIPT" import
  first="$(grep '^create-keychain' "$BATS_TEST_TMPDIR/calls" | cut -d' ' -f3)"
  rm "$BATS_TEST_TMPDIR/calls"
  run -0 "$SCRIPT" import
  second="$(grep '^create-keychain' "$BATS_TEST_TMPDIR/calls" | cut -d' ' -f3)"
  [ -n "$first" ] && [ "$first" != "$second" ]
}

@test "refuses without the certificate, its password or a keychain path, and with a .p12 that isn't base64" {
  run -2 env -u APPLE_DEV_CERT_PASSWORD "$SCRIPT" import
  [[ "$output" == *"not set: APPLE_DEV_CERT_PASSWORD"* ]] || false
  run -2 env -u KEYCHAIN_PATH "$SCRIPT" import
  [[ "$output" == *"not set: KEYCHAIN_PATH"* ]] || false
  APPLE_DEV_CERT_P12='not base64 !!' run -2 "$SCRIPT" import
  [[ "$output" == *"isn't base64"* && "$output" != *"not base64 !!"* ]] || false
  [ ! -e "$BATS_TEST_TMPDIR/calls" ]
}

@test "delete removes the keychain, and does nothing when there is none" {
  run -0 "$SCRIPT" delete
  [ ! -e "$BATS_TEST_TMPDIR/calls" ]
  run -0 "$SCRIPT" import
  run -0 "$SCRIPT" delete
  grep -qx "delete-keychain $KEYCHAIN_PATH" "$BATS_TEST_TMPDIR/calls"
}
