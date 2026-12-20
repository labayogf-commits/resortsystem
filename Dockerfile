FROM php:8.2-apache

RUN docker-php-ext-install pdo_mysql

RUN sed -i 's/Listen 80/Listen 10000/' /etc/apache2/ports.conf \
    && sed -i 's/:80>/:10000>/' /etc/apache2/sites-available/000-default.conf

ENV APACHE_DOCUMENT_ROOT=/var/www/html
WORKDIR /var/www/html

COPY api/ /var/www/html/api/
COPY api/index.php /var/www/html/index.php

EXPOSE 10000
