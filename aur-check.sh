#!/bin/bash
# aur-check - Quick AUR package safety checker
# Usage: aur-check <package-name>

PACKAGE="$1"
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

if [[ -z "$PACKAGE" ]]; then
    echo "Usage: aur-check <package-name>"
    exit 1
fi

echo "=== Checking AUR package: $PACKAGE ==="
echo

# Get package info from AUR API
INFO=$(curl -s "https://aur.archlinux.org/rpc/?v=5&type=info&arg[]=$PACKAGE")

# Check if package exists
if echo "$INFO" | jq -e '.results[0]' > /dev/null 2>&1; then
    # Extract info
    VOTES=$(echo "$INFO" | jq -r '.results[0].NumVotes')
    POPULARITY=$(echo "$INFO" | jq -r '.results[0].Popularity')
    MAINTAINER=$(echo "$INFO" | jq -r '.results[0].Maintainer // "None"')
    LAST_MODIFIED=$(echo "$INFO" | jq -r '.results[0].LastModified')
    OUT_OF_DATE=$(echo "$INFO" | jq -r '.results[0].OutOfDate // "null"')
    
    echo "   Votes: $VOTES"
    echo "   Popularity: $POPULARITY"
    echo "   Maintainer: $MAINTAINER"
    
    # Convert timestamp to date
    LAST_MOD_DATE=$(date -d "@$LAST_MODIFIED" "+%Y-%m-%d")
    echo "   Last Modified: $LAST_MOD_DATE"
    
    # Checks
    echo
    echo "Safety Checks:"
    
    # Vote check
    if [[ $VOTES -lt 10 ]]; then
        echo -e "   ${YELLOW}⚠${NC}  Low vote count ($VOTES) - proceed with caution"
    else
        echo -e "   ${GREEN}✓${NC}  Good vote count ($VOTES)"
    fi
    
    # Out of date check
    if [[ "$OUT_OF_DATE" != "null" ]]; then
        echo -e "   ${RED}✗${NC}  Package flagged as out-of-date!"
    else
        echo -e "   ${GREEN}✓${NC}  Package is up-to-date"
    fi
    
    # Maintainer check
    if [[ "$MAINTAINER" == "None" ]]; then
        echo -e "   ${RED}✗${NC}  No maintainer (orphaned package)!"
    else
        echo -e "   ${GREEN}✓${NC}  Has active maintainer"
    fi
    
    # Age check (last 6 months)
    SIX_MONTHS_AGO=$(date -d "6 months ago" +%s)
    if [[ $LAST_MODIFIED -lt $SIX_MONTHS_AGO ]]; then
        echo -e "   ${YELLOW}⚠${NC}  Not updated in >6 months"
    else
        echo -e "   ${GREEN}✓${NC}  Recently updated"
    fi
    
    echo
    echo "Next steps:"
    echo "   1. Clone: git clone https://aur.archlinux.org/$PACKAGE.git"
    echo "   2. Review PKGBUILD carefully"
    echo "   3. Check for 'SKIP' checksums"
    echo "   4. Verify source URLs"
    echo "   5. Read AUR comments: https://aur.archlinux.org/packages/$PACKAGE"
    
else
    echo -e "${RED}✗${NC} Package '$PACKAGE' not found in AUR"
    exit 1
fi
