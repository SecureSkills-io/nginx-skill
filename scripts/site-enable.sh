#!/bin/bash
# Enable an nginx site

set -e

DOMAIN="${1:-}"

if [ -z "$DOMAIN" ]; then
    echo "Usage: $0 <domain>"
    echo "Example: $0 example.com"
    exit 1
fi

SITE_AVAILABLE="/etc/nginx/sites-available/$DOMAIN"
SITE_ENABLED="/etc/nginx/sites-enabled/$DOMAIN"

if [ ! -f "$SITE_AVAILABLE" ]; then
    echo "Error: Site configuration not found at $SITE_AVAILABLE"
    exit 1
fi

if [ -L "$SITE_ENABLED" ] || [ -f "$SITE_ENABLED" ]; then
    echo "Site $DOMAIN is already enabled"
    exit 0
fi

ln -s "$SITE_AVAILABLE" "$SITE_ENABLED"
echo "✓ Enabled site: $DOMAIN"

# Test and offer to reload
if nginx -t > /dev/null 2>&1; then
    echo "✓ Configuration test passed"
    read -p "Reload nginx now? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        systemctl reload nginx
        echo "✓ Nginx reloaded"
    fi
else
    echo "✗ Configuration test failed:"
    nginx -t
    echo "Removing symlink..."
    rm "$SITE_ENABLED"
    exit 1
fi
