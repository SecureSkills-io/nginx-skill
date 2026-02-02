#!/bin/bash
# Create a new nginx site configuration

set -e

DOMAIN="${1:-}"
ROOT_PATH="${2:-/var/www/$DOMAIN}"
TEMPLATE="${3:-static}"

if [ -z "$DOMAIN" ]; then
    echo "Usage: $0 <domain> [document_root] [template:static|proxy|php]"
    echo "Example: $0 example.com /var/www/example.com static"
    exit 1
fi

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (use sudo)"
    exit 1
fi

SITE_AVAILABLE="/etc/nginx/sites-available/$DOMAIN"
SITE_ENABLED="/etc/nginx/sites-enabled/$DOMAIN"

if [ -f "$SITE_AVAILABLE" ]; then
    echo "Error: Site configuration already exists at $SITE_AVAILABLE"
    exit 1
fi

# Create document root
mkdir -p "$ROOT_PATH"
chown -R www-data:www-data "$ROOT_PATH" 2>/dev/null || chown -R nginx:nginx "$ROOT_PATH" 2>/dev/null || true

# Generate configuration based on template
case "$TEMPLATE" in
    static)
        cat > "$SITE_AVAILABLE" << 'EOF'
server {
    listen 80;
    listen [::]:80;
    server_name {{DOMAIN}} www.{{DOMAIN}};
    root {{ROOT}};
    index index.html index.htm;

    location / {
        try_files $uri $uri/ =404;
    }

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;

    # Logging
    access_log /var/log/nginx/{{DOMAIN}}-access.log;
    error_log /var/log/nginx/{{DOMAIN}}-error.log;
}
EOF
        ;;
    proxy)
        cat > "$SITE_AVAILABLE" << 'EOF'
server {
    listen 80;
    listen [::]:80;
    server_name {{DOMAIN}} www.{{DOMAIN}};

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
    }

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;

    # Logging
    access_log /var/log/nginx/{{DOMAIN}}-access.log;
    error_log /var/log/nginx/{{DOMAIN}}-error.log;
}
EOF
        ;;
    php)
        cat > "$SITE_AVAILABLE" << 'EOF'
server {
    listen 80;
    listen [::]:80;
    server_name {{DOMAIN}} www.{{DOMAIN}};
    root {{ROOT}};
    index index.php index.html index.htm;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/var/run/php/php8.1-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        include fastcgi_params;
    }

    location ~ /\.ht {
        deny all;
    }

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;

    # Logging
    access_log /var/log/nginx/{{DOMAIN}}-access.log;
    error_log /var/log/nginx/{{DOMAIN}}-error.log;
}
EOF
        ;;
    *)
        echo "Unknown template: $TEMPLATE"
        echo "Available templates: static, proxy, php"
        exit 1
        ;;
esac

# Replace placeholders
sed -i "s|{{DOMAIN}}|$DOMAIN|g" "$SITE_AVAILABLE"
sed -i "s|{{ROOT}}|$ROOT_PATH|g" "$SITE_AVAILABLE"

# Create sample index.html for static sites
if [ "$TEMPLATE" == "static" ]; then
    cat > "$ROOT_PATH/index.html" << EOF
<!DOCTYPE html>
<html>
<head>
    <title>Welcome to $DOMAIN</title>
    <style>
        body { font-family: sans-serif; text-align: center; padding: 50px; }
        h1 { color: #333; }
    </style>
</head>
<body>
    <h1>Welcome to $DOMAIN</h1>
    <p>Nginx is successfully configured for this domain.</p>
</body>
</html>
EOF
fi

echo "✓ Created site configuration: $SITE_AVAILABLE"
echo "✓ Document root: $ROOT_PATH"
echo ""
echo "To enable this site, run:"
echo "  sudo ln -s $SITE_AVAILABLE $SITE_ENABLED"
echo "  sudo nginx -t && sudo systemctl reload nginx"
