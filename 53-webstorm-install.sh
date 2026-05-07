#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

export JETBRAINS_PRODUCT_NAME="WebStorm"
export JETBRAINS_PRODUCT_CODE="WS"
export JETBRAINS_COMMAND="webstorm"
export JETBRAINS_DESKTOP_NAME="JavaScript and TypeScript IDE by JetBrains"

bash "$SCRIPT_DIR/lib/jetbrains-product-install.sh" "$@"
