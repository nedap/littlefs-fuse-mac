#!/bin/bash
set -e

if [ $# -lt 1 ]; then
    echo "Usage: $0 <image_file>"
    echo "  Example: $0 fs.img"
    exit 1
fi

IMAGE="$1"

if [ ! -f "$IMAGE" ]; then
    echo "Error: file '$IMAGE' not found"
    exit 1
fi

if [ ! -s "$IMAGE" ]; then
    echo "Error: file '$IMAGE' is empty"
    exit 1
fi

# Collect removable non-image disks (catches SD cards through built-in readers)
DISKS=()
while IFS= read -r dev; do
    INFO=$(diskutil info "$dev" 2>/dev/null)
    if echo "$INFO" | grep -q 'Removable Media:.*Removable' && \
       ! echo "$INFO" | grep -q 'Protocol:.*Disk Image'; then
        DISKS+=("$dev")
    fi
done < <(diskutil list | awk '/^\/dev\/disk/{print $1}')

if [ ${#DISKS[@]} -eq 0 ]; then
    echo "Error: no external physical disks found"
    exit 1
fi

echo "Available external disks:"
for i in "${!DISKS[@]}"; do
    DISK="${DISKS[$i]}"
    INFO=$(diskutil info "$DISK" | awk '
        /Media Name:/   { sub(/.*Media Name:[[:space:]]+/, ""); name=$0 }
        /Disk Size:/    { match($0, /\([^)]+\)/); size=substr($0,RSTART,RLENGTH) }
        END             { printf "%-40s %s", name, size }
    ')
    printf "  %d) %s  %s\n" "$((i+1))" "$DISK" "$INFO"
done

SELECTION=""
while true; do
    read -rp "Select target disk [1-${#DISKS[@]}]: " SELECTION
    if [[ "$SELECTION" =~ ^[0-9]+$ ]] && [ "$SELECTION" -ge 1 ] && [ "$SELECTION" -le "${#DISKS[@]}" ]; then
        break
    fi
    echo "Invalid selection, please enter a number between 1 and ${#DISKS[@]}"
done

TARGET="${DISKS[$((SELECTION-1))]}"
RAW_TARGET="/dev/r${TARGET#/dev/}"

echo ""
echo "Image:  $IMAGE"
echo "Target: $TARGET"
read -rp "Are you sure? This will overwrite $TARGET. [y/N]: " CONFIRM
if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
    echo "Aborted."
    exit 0
fi

echo "Unmounting $TARGET..."
sudo diskutil unmountDisk "$TARGET"

echo "Writing $IMAGE to $RAW_TARGET..."
sudo dd if="$IMAGE" of="$RAW_TARGET" bs=4m
echo "Done. $IMAGE written to $TARGET."
