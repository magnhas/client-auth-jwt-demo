#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

issuer=http://localhost:8080/realms/master
client=jwt-demo

b64() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

# Create the JWT and sign it with the client's private key
header=$(printf '{"alg":"RS256","typ":"JWT"}' | b64)
payload=$(printf '{"iss":"%s","sub":"%s","aud":"%s","jti":"%s","exp":%d}' \
  "$client" "$client" "$issuer" "$(uuidgen)" "$(($(date +%s) + 60))" | b64)
signature=$(printf '%s.%s' "$header" "$payload" | openssl dgst -sha256 -sign client-key.pem -binary | b64)

# Swap it for an access token
curl -s "$issuer/protocol/openid-connect/token" \
  -d grant_type=client_credentials \
  -d client_assertion_type=urn:ietf:params:oauth:client-assertion-type:jwt-bearer \
  -d "client_assertion=$header.$payload.$signature" | jq .
