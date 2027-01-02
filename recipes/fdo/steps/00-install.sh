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

ARCH=$(dpkg --print-architecture)
PACKAGE=
if [ -d "$RUGIX_PROJECT_DIR/$RECIPE_PARAM_PACKAGES" ]; then
    echo "$RECIPE_PARAM_PACKAGES" >> "${LAYER_REBUILD_IF_CHANGED}"
    PACKAGE=$(find "$RUGIX_PROJECT_DIR/$RECIPE_PARAM_PACKAGES" -name "fdo_*_${ARCH}.deb" | sort -V | tail -n1)
fi

echo "Installing fdo. url=$FDO_MFG_URL, package=${PACKAGE:-community repository}" >&2
if [ -n "$PACKAGE" ]; then
    dpkg -i "$PACKAGE"
else
    apt-get install -y --no-install-recommends fdo
fi

echo "FDO_MFG_URL=$FDO_MFG_URL" >> /etc/fdo/fdo.env
if [ -n "$FDO_FACTORY_TOKEN" ]; then
    (umask 077 && echo "$FDO_FACTORY_TOKEN" > /etc/fdo/factory.token)
    echo "FDO_FACTORY_TOKEN_FILE=/etc/fdo/factory.token" >> /etc/fdo/fdo.env
fi

install -D -m 755 "${RECIPE_DIR}/files/fdo-image-settings" -t /usr/libexec/
install -D -m 755 "${RECIPE_DIR}/files/fdo-show-claim-code" -t /usr/libexec/
install -D -m 644 "${RECIPE_DIR}/files/10-image.conf" -t /usr/lib/systemd/system/fdo.service.d/

# The page shows the claim code to everybody in the local network, so it has to be asked for
if [ "$FDO_STATUS_PAGE" = 1 ]; then
    echo "Adding the status page of fdo" >&2
    apt-get install -y --no-install-recommends qrencode
    install -D -m 755 "${RECIPE_DIR}/files/fdo-status-page" -t /usr/libexec/
    install -D -m 644 "${RECIPE_DIR}/files/fdo-status-page.socket" -t /usr/lib/systemd/system/
    install -D -m 644 "${RECIPE_DIR}/files/fdo-status-page@.service" -t /usr/lib/systemd/system/
    install -D -m 644 "${RECIPE_DIR}/files/20-status-page.conf" -t /usr/lib/systemd/system/fdo.service.d/
fi

# The identity of the device must survive firmware updates
install -D -m 644 "${RECIPE_DIR}/files/fdo.toml" -t /etc/rugix/state/

systemctl enable fdo.service fdo-check.timer
