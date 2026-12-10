#!/bin/bash

# Setup keychain to pass passphrase to ssh in cron jobs
[ -z "$HOSTNAME" ] && HOSTNAME="$(uname -n)"
# shellcheck disable=SC1090
[ -f ~/.keychain/"$HOSTNAME"-sh ] && . ~/.keychain/"$HOSTNAME"-sh

# CONFIG {{{
FROM_FOLDER=$HOME
TO_FOLDER="REMOTE_USER@SERVER:REMOTE_PATH/$HOSTNAME/home/${USER:-$(id -un)}"

CONFIG_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/backups/cloud
FILES_FILE=$CONFIG_DIR/bkpHome2Cloud.files
INCLUDE_FILE=$CONFIG_DIR/bkpHome2Cloud.include
EXCLUDE_FILE=$CONFIG_DIR/bkpHome2Cloud.exclude

LOG_FILE=${XDG_CACHE_HOME:-$HOME/.cache}/backups/cloud/bkpHome2Cloud.log
# CONFIG }}}

mkdir -p "$(dirname "$LOG_FILE")"

# Because --files-from disables --recursive in --archive it must enable explicitly.
# No --ignore-errors: with --delete it would remove files on the server even if reading the source failed.
RSYNC_BKP_ARGS=(--recursive --archive --hard-links --modify-window=1 --delete --compress --partial --human-readable --info=progress2)
SSH_ARGS="-v"

# Optional extra include rules
[ -f "$INCLUDE_FILE" ] && RSYNC_BKP_ARGS+=(--include-from="$INCLUDE_FILE")

# Skip files without read access
cd "$FROM_FOLDER" || exit 1
exclude_unreadable=$(mktemp) || exit 1
trap 'rm -f "$exclude_unreadable"' EXIT
find . ! -readable -o -type d ! -executable 2>/dev/null |
sed --expression='s:^\./:/:' --expression='s:[?*\\[]:\\&:g' >> "$exclude_unreadable"

# Backup Local -> Cloud:
rsync "${RSYNC_BKP_ARGS[@]}" --rsh="ssh $SSH_ARGS" --log-file="$LOG_FILE" --files-from="$FILES_FILE" --exclude-from="$EXCLUDE_FILE" --exclude-from="$exclude_unreadable" "$FROM_FOLDER" "$TO_FOLDER"

#  ex: set foldmethod=marker: 
