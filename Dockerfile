FROM php:7.4-apache
# Install required PHP extensions
RUN apt-get update && apt-get install -y \
    libpng-dev \
    libjpeg-dev \
    libonig-dev \
    libxml2-dev \
    zip \
    unzip \
    git \
    curl \
    libzip-dev \
    locales \
    && docker-php-ext-install pdo_mysql mbstring xml zip

# Generate en_US.UTF-8 locale
RUN sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && \
    locale-gen en_US.UTF-8 && \
    update-locale LANG=en_US.UTF-8

ENV LANG en_US.UTF-8
ENV LANGUAGE en_US:en
ENV LC_ALL en_US.UTF-8

# Install Composer
RUN curl -sS https://getcomposer.org/installer | php && \
    mv composer.phar /usr/local/bin/composer

# Enable Apache mod_rewrite
RUN a2enmod rewrite

# Set working directory
WORKDIR /var/www/html

# Copy project files
COPY . .
COPY httpd.conf /etc/apache2/custom-httpd.conf
RUN echo "Include /etc/apache2/custom-httpd.conf" >> /etc/apache2/apache2.conf
COPY mime.types /etc/mime.types
COPY mnbi.medicaltown.net.conf /etc/apache2/sites-available/apache.conf
# Enable custom Apache site and disable default
RUN a2ensite apache.conf && a2dissite 000-default.conf 

#Install Oil CLI globally
RUN curl -L https://get.fuelphp.com/oil | sh

# install php dependecies 
RUN composer install --no-interaction --prefer-dist --optimize-autoloader

# Only now create the symlink (after oil is installed by composer)
RUN if [ -f fuel/packages/oil/oil ]; then \
      ln -s /var/www/html/fuel/packages/oil/oil /usr/local/bin/oil && chmod +x /usr/local/bin/oil; \
    else \
      echo "Oil CLI not found, skipping symlink"; \
    fi

RUN mkdir -p /etc/apache2/logs/


# Set permissions
RUN chmod -R 755 /var/www/html
RUN chown -R www-data:www-data /var/www/html

# Expose Apache port
EXPOSE 80

RUN apachectl configtest

#CMD ["bash", "-c", "apachectl configtest && tail -f /var/log/apache2/error.log"]
# Default command
CMD ["apache2-foreground"]
