#!/bin/sh
set -eu

[ "${CONFIGURATION}" = Release-Store ] || exit 0
resources="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"
for strings in "$resources"/*.lproj/InfoPlist.strings; do
    [ -f "$strings" ] || continue
    /usr/bin/plutil -lint "$strings" >/dev/null
    if /usr/bin/plutil -extract NSLocalNetworkUsageDescription raw -o - "$strings" >/dev/null 2>&1; then
        /usr/bin/plutil -remove NSLocalNetworkUsageDescription "$strings"
    fi
done
