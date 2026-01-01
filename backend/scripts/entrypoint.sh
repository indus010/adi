#!/bin/sh
set -eu

# Use PORT from environment, default to 8000
PORT="${PORT:-8000}"

echo "-----------------------------------------"
echo " Starting SoulSupport Backend Entrypoint "
echo "-----------------------------------------"
echo "PORT: ${PORT}"
echo "DJANGO_SETTINGS_MODULE: ${DJANGO_SETTINGS_MODULE:-core.settings}"
echo "-----------------------------------------"

# Database wait configuration
WAIT_SECONDS="${DB_WAIT_SECONDS:-30}"
FAIL_ON_DB_WAIT="${FAIL_ON_DB_WAIT:-0}"

# Wait for DB if DATABASE_URL exists
if [ -n "${DATABASE_URL:-}" ]; then
  echo "Waiting up to ${WAIT_SECONDS}s for database to be reachable..."
  n=0
  until python - << 'PY' > /dev/null 2>&1
import os, django, sys
os.environ.setdefault("DJANGO_SETTINGS_MODULE", os.environ.get("DJANGO_SETTINGS_MODULE", "core.settings"))
try:
    django.setup()
    from django.db import connections
    connections['default'].cursor()
    sys.exit(0)
except Exception:
    sys.exit(1)
PY
  do
    n=$((n+1))
    if [ "$n" -ge "$WAIT_SECONDS" ]; then
      echo "⚠️ Database not reachable after ${n}s."
      if [ "$FAIL_ON_DB_WAIT" = "1" ]; then
        echo "Exiting due to DB wait timeout (FAIL_ON_DB_WAIT=1)."
        exit 1
      else
        echo "Continuing startup despite DB being unreachable."
        break
      fi
    fi
    echo "DB not ready yet — retrying in 1s (${n}/${WAIT_SECONDS})..."
    sleep 1
  done
fi

echo "Collecting static files..."
python manage.py collectstatic --noinput || echo "Warning: collectstatic failed, continuing..."

echo "Applying database migrations..."
python manage.py migrate --noinput || echo "Warning: migrate failed, continuing..."

# Create superuser automatically if environment variables exist
if [ -n "${DJANGO_SUPERUSER_USERNAME:-}" ] && \
   [ -n "${DJANGO_SUPERUSER_EMAIL:-}" ] && \
   [ -n "${DJANGO_SUPERUSER_PASSWORD:-}" ]; then

  echo "Ensuring superuser exists..."
  python manage.py shell - << EOF
from django.contrib.auth import get_user_model
User = get_user_model()
username="${DJANGO_SUPERUSER_USERNAME}"
email="${DJANGO_SUPERUSER_EMAIL}"
password="${DJANGO_SUPERUSER_PASSWORD}"

if not User.objects.filter(username=username).exists():
    User.objects.create_superuser(username, email, password)
    print("Superuser created:", username)
else:
    print("Superuser already exists:", username)
EOF

fi

echo "-----------------------------------------"
echo " Starting Daphne ASGI server on port ${PORT}"
echo "-----------------------------------------"

exec daphne -b 0.0.0.0 -p "${PORT}" core.asgi:application
