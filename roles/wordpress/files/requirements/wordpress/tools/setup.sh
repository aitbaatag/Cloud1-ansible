#!/bin/sh
set -eu

wp() {
  runuser -u www-data -- wp --path=/var/www/html "$@"
}

# Docker can restart containers in any order when the host reboots.
attempt=0
until MYSQL_PWD="$WORDPRESS_DB_PASSWORD" mariadb --protocol=tcp \
  --host="$WORDPRESS_DB_HOST" --user="$WORDPRESS_DB_USER" \
  --database="$WORDPRESS_DB_NAME" --execute='SELECT 1' >/dev/null 2>&1; do
  attempt=$((attempt + 1))
  if [ "$attempt" -ge 60 ]; then
    echo "WordPress could not connect to MariaDB using its configured credentials" >&2
    exit 1
  fi
  sleep 2
done

chown www-data:www-data /var/www/html
if [ ! -f wp-config.php ]; then
  wp core download --force
  wp config create \
    --dbname="$WORDPRESS_DB_NAME" \
    --dbuser="$WORDPRESS_DB_USER" \
    --dbpass="$WORDPRESS_DB_PASSWORD" \
    --dbhost="$WORDPRESS_DB_HOST" \
    --skip-check
fi

if ! wp core is-installed; then
  wp core install \
    --url="$WORDPRESS_SITE_URL" \
    --title="$WORDPRESS_SITE_TITLE" \
    --admin_user="$WORDPRESS_ADMIN_USER" \
    --admin_password="$WORDPRESS_ADMIN_PASSWORD" \
    --admin_email="$WORDPRESS_ADMIN_EMAIL"
fi

if ! wp user get "$WORDPRESS_USER" --field=ID >/dev/null 2>&1; then
  wp user create "$WORDPRESS_USER" "$WORDPRESS_USER_EMAIL" \
    --user_pass="$WORDPRESS_USER_PASSWORD" --role=subscriber
fi

exec php-fpm8.2 -F
