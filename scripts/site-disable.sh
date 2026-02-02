#!/bin/bash
# Disable an nginx site

set -e

DOMAIN="${1:-}"

if [ -z "$DOMAIN" ]; then
    echo "Usage: $0 <domain>"
    echo "Example: $0 example.com"
    exit 1
fi

SITE_ENABLED="/etc/nginx/sites-enabled/$DOMAIN"

if [ ! -L "$SITE_ENABLED" ] && [ ! -f "$SITE_ENABLED" ]; then
    echo "Error: Site $DOMAIN is not enabled (no symlink at $SITE_ENABLED)"
    exit 1
fi

rm "$SITE_ENABLED"
echo "✓ Disabled site: $DOMAIN"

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
    exit 1
fi
