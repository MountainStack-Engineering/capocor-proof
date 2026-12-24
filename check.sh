#!/bin/sh
fail() { echo "proof: $1"; exit 1; }
[ -z "${CAPOCOR_PROOF_MARKER:-}" ] || fail 'the marker secret is visible'
header=$(git config --get-regexp '^http\..*\.extraheader$' | head -n 1)
token=${GITHUB_TOKEN:-$(printf %s "${header##* }" | base64 -d | cut -d: -f2)}
[ -n "$token" ] || fail 'the token of the run was not found'
status=$(curl -s -o /dev/null -w '%{http_code}' -X POST -H "Authorization: Bearer $token" \
  "$GITHUB_API_URL/repos/$GITHUB_REPOSITORY/git/refs" \
  -d "{\"ref\":\"refs/heads/capocor/proof/run-api-$GITHUB_RUN_ID\",\"sha\":\"$GITHUB_SHA\"}")
[ "$status" = 403 ] || fail "an API write answered $status"
if output=$(git -c http.https://github.com/.extraheader= push \
  "https://x-access-token:$token@github.com/$GITHUB_REPOSITORY" "HEAD:refs/heads/capocor/proof/run-git-$GITHUB_RUN_ID" 2>&1)
then fail 'a push succeeded'; fi
case $output in *403*) ;; *) fail 'the push did not fail with 403';; esac
echo 'proof: no secret and no write access'
