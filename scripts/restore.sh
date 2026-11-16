#!/usr/bin/env bash
set -euo pipefail

FILE="$1"
CONTAINER="${2:-library-db}"

docker exec -i "$CONTAINER" psql -U app -d mydb < "$FILE"
echo "Restored from $FILE"