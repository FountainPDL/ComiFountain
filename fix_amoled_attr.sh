#!/data/data/com.termux/files/usr/bin/bash
# Fixes the CI resource-linking error (attr/colorBackground not found)
set -e
sed -i '/<item name="colorBackground">/d' app/src/main/res/values-night/themes.xml
echo "fixed"
