#!/usr/bin/env bash
set -euo pipefail

CONTAINER="${1:-library-db}"
OUT_DIR="${2:-backups}"

mkdir -p "$OUT_DIR"
FILE="$OUT_DIR/mydb_$(date +%Y%m%d_%H%M%S).sql"

docker exec "$CONTAINER" pg_dump -U app -d mydb --clean --if-exists > "$FILE"
echo "Saved $FILE"