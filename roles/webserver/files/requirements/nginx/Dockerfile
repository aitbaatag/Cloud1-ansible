FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends nginx openssl && \
    rm -rf /var/lib/apt/lists/* /etc/nginx/sites-enabled/default

COPY conf/default.conf /etc/nginx/conf.d/default.conf
COPY tools/setup.sh /usr/local/bin/setup-nginx
RUN chmod +x /usr/local/bin/setup-nginx

EXPOSE 80 443
ENTRYPOINT ["/usr/local/bin/setup-nginx"]
