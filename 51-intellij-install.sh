#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

export JETBRAINS_PRODUCT_NAME="IntelliJ IDEA Ultimate"
export JETBRAINS_PRODUCT_CODE="IIU"
export JETBRAINS_COMMAND="idea"
export JETBRAINS_DESKTOP_NAME="Java and Kotlin IDE by JetBrains"

bash "$SCRIPT_DIR/lib/jetbrains-product-install.sh" "$@"
