#!/bin/bash
#===============================================================
# Nom     : sauvegarde.sh
# Objet   : Archive /srv/sonagri et /etc dans /srv/sauvegardes/AAAA-MM-JJ/
# Auteur  : Chav
# Date    : 2026-12-10
# Usage   : sudo /opt/sonagri/scripts/sauvegarde.sh
# Cron    : 0 2 * * * /opt/sonagri/scripts/sauvegarde.sh >> /var/log/sauvegarde.log 2>&1
#===============================================================

set -euo pipefail

DESTINATION="/srv/sauvegardes/$(/usr/bin/date +%Y-%m-%d)"
ARCHIVE="$DESTINATION/sonagri-etc_$(/usr/bin/date +%H%M%S).tar.gz"

log() {
    echo "[$(/usr/bin/date '+%Y-%m-%d %H:%M:%S')] [$1] $2"
}

main() {
    [[ $EUID -eq 0 ]] || { log "FATAL" "Ce script doit être lancé en root."; exit 1; }

    log "INFO" "Début de la sauvegarde"
    /usr/bin/mkdir -p "$DESTINATION"
    /usr/bin/chmod 700 /srv/sauvegardes

    /usr/bin/tar -czf "$ARCHIVE" -C / srv/sonagri etc
    /usr/bin/chmod 600 "$ARCHIVE"

    log "OK" "Archive créée : $ARCHIVE ($(/usr/bin/du -h "$ARCHIVE" | /usr/bin/cut -f1))"
}

main "$@"
