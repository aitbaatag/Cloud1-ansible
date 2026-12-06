#!/bin/sh
set -eu

: "${SITE_HOST:?set SITE_HOST}"
case "$SITE_HOST" in
  *[!0-9.]*) san="DNS:$SITE_HOST" ;;
  *) san="IP:$SITE_HOST" ;;
esac

tls_dir=/etc/nginx/tls
mkdir -p "$tls_dir"
umask 077

if [ ! -s "$tls_dir/site.key" ] || [ ! -s "$tls_dir/site.crt" ] ||
   [ "$(cat "$tls_dir/site-host" 2>/dev/null || true)" != "$SITE_HOST" ] ||
   ! openssl x509 -checkend 0 -noout -in "$tls_dir/site.crt" >/dev/null; then
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout "$tls_dir/site.key.new" -out "$tls_dir/site.crt.new" \
    -subj "/CN=Cloud-1" -addext "subjectAltName=$san"
  mv "$tls_dir/site.key.new" "$tls_dir/site.key"
  mv "$tls_dir/site.crt.new" "$tls_dir/site.crt"
  printf '%s\n' "$SITE_HOST" > "$tls_dir/site-host"
fi

exec nginx -g 'daemon off;'
