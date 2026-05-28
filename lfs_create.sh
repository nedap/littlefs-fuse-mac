#!/bin/bash
set -e

if [ $# -lt 3 ]; then
    echo "Usage: $0 <image_file> <block_size> <block_count>"
    echo "  Example: $0 fs.img 4096 256"
    exit 1
fi

IMAGE="$1"
BLOCK_SIZE="$2"
BLOCK_COUNT="$3"

dd if=/dev/zero of="$IMAGE" bs="$BLOCK_SIZE" count="$BLOCK_COUNT"

DISK=$(hdiutil attach -imagekey diskimage-class=CRawDiskImage -nomount "$IMAGE" | awk '{print $1}')
echo "Attached $IMAGE as $DISK"

./lfs --block_size="$BLOCK_SIZE" --block_count="$BLOCK_COUNT" --format "$DISK"
echo "Formatted $DISK (block_size=$BLOCK_SIZE, block_count=$BLOCK_COUNT)"
