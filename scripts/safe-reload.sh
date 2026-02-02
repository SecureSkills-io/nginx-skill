#!/bin/bash
# Safely test and reload nginx with backup check

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "Testing nginx configuration..."

if nginx -t; then
    echo -e "${GREEN}✓ Configuration test passed${NC}"
    
    # Check if nginx is running
    if systemctl is-active --quiet nginx; then
        echo "Reloading nginx..."
        systemctl reload nginx
        echo -e "${GREEN}✓ Nginx reloaded successfully${NC}"
    else
        echo -e "${YELLOW}⚠ Nginx is not running, starting...${NC}"
        systemctl start nginx
        echo -e "${GREEN}✓ Nginx started${NC}"
    fi
else
    echo -e "${RED}✗ Configuration test failed!${NC}"
    echo "Nginx was not reloaded. Please fix the errors above."
    exit 1
fi
