#!/bin/bash
set -e

if [ $# -lt 1 ]; then
    echo "Usage: $0 <image_file> [block_size] [block_count]"
    exit 1
fi

IMAGE="$1"
BLOCK_SIZE="$2"
BLOCK_COUNT="$3"

if [ ! -f "$IMAGE" ]; then
    echo "Error: file '$IMAGE' not found"
    exit 1
fi

MOUNTPOINT="${IMAGE%.img}_mount"

DISK=$(hdiutil attach -imagekey diskimage-class=CRawDiskImage -nomount "$IMAGE" | awk '{print $1}')
echo "Attached $IMAGE as $DISK"

mkdir -p "$MOUNTPOINT"

EXTRA_ARGS=""
[ -n "$BLOCK_SIZE" ] && EXTRA_ARGS="$EXTRA_ARGS --block_size=$BLOCK_SIZE"
[ -n "$BLOCK_COUNT" ] && EXTRA_ARGS="$EXTRA_ARGS --block_count=$BLOCK_COUNT"

./lfs $EXTRA_ARGS "$DISK" "$MOUNTPOINT"
