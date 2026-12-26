# syntax=docker/dockerfile:1
# ---------------------------------------------------------------------------
# Image WordPress durcie
#  - execution en utilisateur non-root (UID 33, www-data), Apache sur le port 8080
#  - aucune information de version exposee (Apache, PHP)
#  - themes et plugins personnalises integres a l'image (infrastructure immuable)
#  - themes et plugins par defaut inutiles supprimes
# L'image de base suit la branche majeure 7 de WordPress avec PHP 8.3. Le pipeline (Trivy) bloque
# toute vulnerabilite CRITICAL ou HIGH corrigeable. Pour figer, remplacer par un digest sha256.
# ---------------------------------------------------------------------------
ARG WORDPRESS_IMAGE=wordpress:7-php8.3-apache
FROM ${WORDPRESS_IMAGE}

LABEL org.opencontainers.image.title="devsecops-wordpress" \
      org.opencontainers.image.description="WordPress durci (non-root, PHP et Apache durcis)" \
      org.opencontainers.image.source="https://github.com/CHANGE_ME/devsecops-wordpress"

# Correctifs de securite Debian publies apres la construction de l'image de base
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

# --- Apache : port 8080, modules, durcissement ----------------------------------
COPY config/apache-security.conf /etc/apache2/conf-available/zz-security.conf
COPY config/apache-remoteip.conf /etc/apache2/conf-available/zz-remoteip.conf
COPY config/php-hardening.ini    /usr/local/etc/php/conf.d/zz-hardening.ini

RUN set -eux; \
    sed -ri 's/Listen 80$/Listen 8080/; s/Listen 443$/Listen 8443/' /etc/apache2/ports.conf; \
    sed -ri 's/<VirtualHost \*:80>/<VirtualHost *:8080>/' /etc/apache2/sites-available/000-default.conf; \
    a2enmod headers remoteip; \
    a2enconf zz-security zz-remoteip; \
    a2dismod -f status autoindex || true; \
    a2disconf other-vhosts-access-log || true; \
    # Les journaux sont geres par zz-security.conf (pipe vers stdout/stderr) : retirer ceux du vhost par defaut
    sed -ri '/^\s*(ErrorLog|CustomLog)\s/d' /etc/apache2/sites-available/000-default.conf; \
    # Repertoires d'execution inscriptibles par l'utilisateur non-root
    mkdir -p /var/run/apache2 /var/lock/apache2; \
    chown -R 33:33 /var/run/apache2 /var/lock/apache2 /var/log/apache2; \
    # Les televersements vivent sur un volume persistant monte sur /data/uploads
    mkdir -p /data/uploads; \
    chown -R 33:33 /data; \
    rm -rf /usr/src/wordpress/wp-content/plugins/akismet /usr/src/wordpress/wp-content/plugins/hello.php; \
    ln -s /data/uploads /usr/src/wordpress/wp-content/uploads

# --- Code personnalise (analyse par SonarQube dans le pipeline) -------------------
COPY --chown=33:33 wp-content/ /usr/src/wordpress/wp-content/

USER 33:33
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD php -r 'exit(@fsockopen("127.0.0.1", 8080) ? 0 : 1);'
