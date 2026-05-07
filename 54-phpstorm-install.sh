#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

export JETBRAINS_PRODUCT_NAME="PhpStorm"
export JETBRAINS_PRODUCT_CODE="PS"
export JETBRAINS_COMMAND="phpstorm"
export JETBRAINS_DESKTOP_NAME="PHP IDE by JetBrains"

bash "$SCRIPT_DIR/lib/jetbrains-product-install.sh" "$@"
