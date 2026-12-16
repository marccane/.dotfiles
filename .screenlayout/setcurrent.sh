#!/bin/bash
# Make one of the layouts in this folder the one the LightDM greeter uses.
#
#   ./setcurrent.sh 120hz.sh     (or just: ./setcurrent.sh 120hz)
#
# LightDM runs display-setup-script as root, so it can't be a file under ~ (anything running
# as markus could change it). It is a root-owned copy, /etc/lightdm/screenlayout.sh, and
# current.sh is a symlink to it, so `cat current.sh` shows what the greeter runs.
# This shows what changes, then copies the layout there with sudo (asks for the password).
# Don't add a NOPASSWD rule for it: anything running as markus could then put its own
# code in a script that root runs.
set -euo pipefail

DIR=$(dirname "$(readlink -f "$0")")
TARGET=/etc/lightdm/screenlayout.sh
SELF=$(basename "$0")

layouts() {
    local f found=()
    for f in "$DIR"/*.sh; do
        f=${f##*/}
        [ -f "$DIR/$f" ] && [ ! -L "$DIR/$f" ] && [ "$f" != "$SELF" ] && found+=("$f")
    done
    echo "${found[*]}"
}

if [ $# -ne 1 ]; then
    echo "usage: $SELF LAYOUT    (one of: $(layouts))" >&2
    exit 1
fi

NAME=${1##*/}                       # only layouts in this folder
[ -e "$DIR/$NAME" ] || NAME=$NAME.sh
SRC=$DIR/$NAME
if [ ! -f "$SRC" ] || [ -L "$SRC" ] || [ "$NAME" = "$SELF" ]; then
    echo "$SELF: '$1' is not a layout in $DIR (one of: $(layouts))" >&2
    exit 1
fi

if cmp -s "$SRC" "$TARGET"; then
    echo "$NAME is already the greeter's layout"
    exit 0
fi
diff -u --label "$TARGET (now)" --label "$NAME" "$TARGET" "$SRC" || true

# Our shell opens the layout and root reads it from stdin, so root only ever gets
# what markus can read (a symlink swapped in can't make it copy a root-only file).
sudo install -o root -g root -m 755 /dev/stdin "$TARGET" < "$SRC"
echo "The greeter now runs $NAME (from its next start: boot, logout or user switch)."
