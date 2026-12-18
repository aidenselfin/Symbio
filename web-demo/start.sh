#!/bin/sh
# 이 컴퓨터에서 실행: ./web-demo/start.sh   (같은 와이파이에 열기: HOST=0.0.0.0 ./web-demo/start.sh)
set -eu
cd -- "$(dirname -- "$0")"
exec python3 server.py --host "${HOST:-127.0.0.1}" --port "${PORT:-8787}"
