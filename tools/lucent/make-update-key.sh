#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Part of Lucent, a modified version of PushFPS (itself a modified version of Veyra).
#
# Makes Lucent's own update-signing key (RSA-3072), so the app installs your releases in one click.
#   bash tools/lucent/make-update-key.sh
# Then:
#   1. GitHub > your Lucent repository > Settings > Secrets and variables > Actions > New repository
#      secret: name UPDATE_SIGNING_KEY, value = the whole content of lucent-update-private.pem.
#   2. Paste the printed kUpdatePublicKeyPem lines into include/veyra/Brand.h (replacing = "";), commit, push.
#   3. Keep lucent-update-private.pem somewhere safe and OUT of the repository (.gitignore skips *.pem),
#      or delete it once the secret is saved: a new key only means releases signed before it are not
#      installed in one click.
set -euo pipefail
out="${1:-lucent-update-private.pem}"
if [ -e "$out" ]; then echo "$out already exists; not overwriting it" >&2; exit 1; fi
umask 077
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "$out" 2>/dev/null
pub=$(openssl pkey -in "$out" -pubout)
echo "Private key written to $out (the UPDATE_SIGNING_KEY secret)."
echo
echo "Put this in include/veyra/Brand.h:"
echo
echo "inline constexpr const char* kUpdatePublicKeyPem ="
while IFS= read -r line; do printf '    "%s\\n"\n' "$line"; done <<< "$pub"
echo "    ;"
