#!/bin/sh
set -eu
password=$(printf '%s' "$REDISCLI_AUTH" | od -v -An -tx1 | tr -d ' \n' | sed 's/../\\x&/g')
exec docker-entrypoint.sh redis-server - <<EOF
dir /data
save 60 1
loglevel warning
requirepass "$password"
EOF
