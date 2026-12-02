#!/bin/sh
set -e

cd /var/www/html

mkdir -p storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs bootstrap/cache
chown -R www-data:www-data storage bootstrap/cache

if [ -n "${DB_HOST:-}" ]; then
    echo "[entrypoint] Waiting for MySQL at ${DB_HOST}:${DB_PORT:-3306}..."
    MAX_TRIES=30
    COUNT=0
    until mysqladmin ping -h "$DB_HOST" -P "${DB_PORT:-3306}" -u "${DB_USERNAME:-formengine}" -p"${DB_PASSWORD:-}" --silent 2>/dev/null; do
        COUNT=$((COUNT + 1))
        if [ "$COUNT" -ge "$MAX_TRIES" ]; then
            echo "[entrypoint] ERROR: MySQL not reachable after ${MAX_TRIES} attempts."
            exit 1
        fi
        sleep 2
    done
    echo "[entrypoint] MySQL is ready."

    if [ "$1" = "php-fpm" ]; then
        php artisan package:discover --ansi || true
        php artisan storage:link --force || true
        php artisan migrate --force || true
        php artisan config:cache
        php artisan route:cache
        php artisan view:cache
    fi
fi

exec "$@"
