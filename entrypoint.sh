#!/bin/bash
set -e

# Remove a potentially pre-existing server.pid for Rails
if [ -f tmp/pids/server.pid ]; then
  echo "Removing existing server.pid..."
  rm -f tmp/pids/server.pid
fi

# # Wait for database to be ready
# echo "Waiting for database to be ready..."
# TIMEOUT=30
# ELAPSED=0

# until nc -z db 3306 || [ $ELAPSED -eq $TIMEOUT ]; do
#   echo "Database is unavailable - sleeping"
#   sleep 1
#   ELAPSED=$((ELAPSED + 1))
# done

# if [ $ELAPSED -eq $TIMEOUT ]; then
#   echo "Database connection timeout after ${TIMEOUT} seconds"
#   exit 1
# fi

# echo "Database is ready!"

# Execute the main command
exec "$@"
