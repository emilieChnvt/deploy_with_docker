FROM frankenphp_base AS frankenphp_prod

ENV APP_ENV=prod

RUN mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

COPY --link frankenphp/conf.d/20-app.prod.ini $PHP_INI_DIR/app.conf.d/

# Installer dépendances PHP sans exécuter les scripts (mais AVEC autoloader)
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
