#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

export JETBRAINS_PRODUCT_NAME="CLion"
export JETBRAINS_PRODUCT_CODE="CL"
export JETBRAINS_COMMAND="clion"
export JETBRAINS_DESKTOP_NAME="C and C++ IDE by JetBrains"

bash "$SCRIPT_DIR/lib/jetbrains-product-install.sh" "$@"
