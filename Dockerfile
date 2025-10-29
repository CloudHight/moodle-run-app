# Use the official PHP 8.3 image as a base
FROM php:8.3-apache

# -----------------------------------------------------------
# 1. Install required packages and PHP extensions
# -----------------------------------------------------------
RUN apt-get update && \
    apt-get install -y --no-install-recommends unzip git curl wget gnupg ca-certificates \
    lsb-release bash procps libzip-dev libjpeg-dev libpng-dev libfreetype6-dev libicu-dev libxml2-dev && \
    docker-php-ext-configure gd --with-freetype --with-jpeg && \
    docker-php-ext-install mysqli pdo pdo_mysql zip gd intl soap exif && \
    docker-php-ext-enable mysqli pdo_mysql zip gd intl soap exif && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------
# Install and link New Relic PHP agent properly for PHP 8.3
# -----------------------------------------------------------
RUN apt-get update && apt-get install -y wget gnupg ca-certificates lsb-release bash procps && \
    wget -O - https://download.newrelic.com/548C16BF.gpg | gpg --dearmor -o /usr/share/keyrings/newrelic-archive-keyring.gpg && \
    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/newrelic-archive-keyring.gpg] https://download.newrelic.com/apt newrelic non-free" \
      > /etc/apt/sources.list.d/newrelic.list && \
    apt-get update && \
    apt-get install -y newrelic-php5 && \
    export NR_INSTALL_USE_CP_NOT_LN=1 NR_INSTALL_SILENT=1 && \
    PHP_PATH=$(command -v php) && \
    NEWRELIC_INSTALL_PATH=$(dirname $(dirname $PHP_PATH)) && \
    /usr/bin/newrelic-install install && \
    cp $(find / -name "newrelic.so" 2>/dev/null | head -1) $(php -r 'echo ini_get("extension_dir");')/newrelic.so || true && \
    apt-get clean && rm -rf /var/lib/apt/lists/*


# -----------------------------------------------------------
# 3. Configure New Relic environment variables
# -----------------------------------------------------------
ENV NEW_RELIC_LICENSE_KEY=""
ENV NEW_RELIC_APP_NAME="Moodle-LMS"

RUN echo "extension=newrelic.so" > /usr/local/etc/php/conf.d/newrelic.ini && \
    echo "newrelic.license=${NEW_RELIC_LICENSE_KEY}" >> /usr/local/etc/php/conf.d/newrelic.ini && \
    echo "newrelic.appname=${NEW_RELIC_APP_NAME}" >> /usr/local/etc/php/conf.d/newrelic.ini && \
    echo "newrelic.daemon.dont_launch=0" >> /usr/local/etc/php/conf.d/newrelic.ini

# -----------------------------------------------------------
# 4. Clone Moodle repository and configure
# -----------------------------------------------------------
RUN git clone git://git.moodle.org/moodle.git && \
    cd moodle && \
    git branch --track MOODLE_405_STABLE origin/MOODLE_405_STABLE && \
    git checkout MOODLE_405_STABLE && \
    cp -rf ./* /var/www/html/

RUN echo "max_input_vars=5000" >> /usr/local/etc/php/conf.d/docker-php-moodle.ini && \
    echo "opcache.enable=1" >> /usr/local/etc/php/conf.d/docker-php-moodle.ini

# -----------------------------------------------------------
# 5. Moodle data directory and permissions
# -----------------------------------------------------------
RUN mkdir -p /var/www/moodledata
WORKDIR /var/www/html
RUN chown -R www-data:www-data /var/www && chmod -R 755 /var/www

# -----------------------------------------------------------
# 6. Expose web port and start Apache
# -----------------------------------------------------------
EXPOSE 80
CMD ["apache2-foreground"]