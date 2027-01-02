#!/bin/bash
set -e

# Rebuild the layer if the environment changes.
echo ".env" >> "${LAYER_REBUILD_IF_CHANGED}"

if [ -f "$RUGIX_PROJECT_DIR/.env" ]; then
    # shellcheck disable=SC1091
    . "$RUGIX_PROJECT_DIR/.env"
fi

FDO_MFG_URL="${FDO_MFG_URL:-$RECIPE_PARAM_MFG_URL}"
if [ -z "$FDO_MFG_URL" ]; then
    echo "Skipping fdo as FDO_MFG_URL is not set" >&2
    exit 0
fi

# Only now, as a folder that does not exist causes a rebuild each time
echo "$RECIPE_PARAM_PACKAGES" >> "${LAYER_REBUILD_IF_CHANGED}"

ARCH=$(dpkg --print-architecture)
PACKAGE=$(find "$RUGIX_PROJECT_DIR/$RECIPE_PARAM_PACKAGES" -name "fdo_*_${ARCH}.deb" 2>/dev/null | sort -V | tail -n1)
if [ -z "$PACKAGE" ]; then
    echo "FDO_MFG_URL is set, but there is no package fdo_*_${ARCH}.deb in the folder $RECIPE_PARAM_PACKAGES of the project" >&2
    exit 1
fi

echo "Installing fdo from $(basename "$PACKAGE"). url=$FDO_MFG_URL" >&2
dpkg -i "$PACKAGE"

echo "FDO_MFG_URL=$FDO_MFG_URL" >> /etc/fdo/fdo.env
if [ -n "$FDO_FACTORY_TOKEN" ]; then
    (umask 077 && echo "$FDO_FACTORY_TOKEN" > /etc/fdo/factory.token)
    echo "FDO_FACTORY_TOKEN_FILE=/etc/fdo/factory.token" >> /etc/fdo/fdo.env
fi

install -D -m 755 "${RECIPE_DIR}/files/fdo-image-settings" -t /usr/libexec/
install -D -m 755 "${RECIPE_DIR}/files/fdo-show-claim-code" -t /usr/libexec/
install -D -m 644 "${RECIPE_DIR}/files/10-image.conf" -t /usr/lib/systemd/system/fdo.service.d/

# The identity of the device must survive firmware updates
install -D -m 644 "${RECIPE_DIR}/files/fdo.toml" -t /etc/rugix/state/

systemctl enable fdo.service fdo-check.timer
