#!/bin/sh
set -eu
password=$(printf '%s' "$REDISCLI_AUTH" | od -v -An -tx1 | tr -d ' \n' | sed 's/../\\x&/g')
exec docker-entrypoint.sh redis-server - <<EOF
dir /data
appendonly no
save ""
requirepass "$password"
EOF
