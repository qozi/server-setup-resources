#!/bin/sh
set -eu
export REDIS_URL="redis://:${REDIS_PASSWORD}@redis:6379"
export REDIS_RATE_LIMIT_URL="redis://:${REDIS_PASSWORD}@redis:6379"
exec node dist/src/harness.js --start-docker
