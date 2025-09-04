# syntax=docker/dockerfile:1
# ========================================================
# Base FrankenPHP image
# ========================================================
FROM dunglas/frankenphp:1-php8.4 AS frankenphp_base

WORKDIR /app
VOLUME /app/var/

# Installer dépendances système
RUN apt-get update && apt-get install -y --no-install-recommends \
    git unzip libicu-dev libpq-dev libzip-dev \
    acl file gettext neovim make \
    && rm -rf /var/lib/apt/lists/*

# Installer extensions PHP utiles
RUN set -eux; \
    install-php-extensions \
        @composer \
        apcu \
        intl \
        opcache \
        zip \
        curl \
        gd \
        pdo_pgsql \
        mbstring

# Composer en superuser
ENV COMPOSER_ALLOW_SUPERUSER=1
ENV MERCURE_TRANSPORT_URL=bolt:///data/mercure.db
ENV PHP_INI_SCAN_DIR=":$PHP_INI_DIR/app.conf.d"

# Copier configs de base
COPY --link frankenphp/conf.d/10-app.ini $PHP_INI_DIR/app.conf.d/
COPY --link --chmod=755 frankenphp/docker-entrypoint.sh /usr/local/bin/docker-entrypoint
COPY --link frankenphp/Caddyfile /etc/frankenphp/Caddyfile

ENTRYPOINT ["docker-entrypoint"]
HEALTHCHECK --start-period=60s CMD curl -f http://localhost:2019/metrics || exit 1
CMD ["frankenphp", "run", "--config", "/etc/frankenphp/Caddyfile"]

# ========================================================
# Dev FrankenPHP image
# ========================================================
FROM frankenphp_base AS frankenphp_dev

ENV APP_ENV=dev
ENV XDEBUG_MODE=off
ENV FRANKENPHP_WORKER_CONFIG=watch

RUN mv "$PHP_INI_DIR/php.ini-development" "$PHP_INI_DIR/php.ini"

# Installer Xdebug
RUN set -eux; \
    install-php-extensions xdebug

COPY --link frankenphp/conf.d/20-app.dev.ini $PHP_INI_DIR/app.conf.d/

CMD ["frankenphp", "run", "--config", "/etc/frankenphp/Caddyfile", "--watch"]

# ========================================================
# Prod FrankenPHP image
# ========================================================
FROM frankenphp_base AS frankenphp_prod

ENV APP_ENV=prod

RUN mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

COPY --link frankenphp/conf.d/20-app.prod.ini $PHP_INI_DIR/app.conf.d/

# Installer dépendances PHP sans scripts (mais AVEC autoloader)
COPY --link composer.* symfony.* ./
RUN set -eux; \
    composer install --no-cache --prefer-dist --no-dev --no-scripts --no-progress

# Copier le code source
COPY --link . ./
RUN rm -Rf frankenphp/

# Préparer l’autoloader + env + assets
RUN set -eux; \
    mkdir -p var/cache var/log; \
    composer dump-autoload --classmap-authoritative --no-dev; \
    composer dump-env prod; \
    composer run-script --no-dev post-install-cmd; \
    bin/console asset-map:compile; \
    chmod +x bin/console; \
    sync
