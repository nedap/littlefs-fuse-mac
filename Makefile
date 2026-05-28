TARGET = lfs

OS := $(shell uname -s)

CC = cc
AR = ar
SIZE = size

LFS_DIR ?= littlefs

SRC += $(wildcard *.c $(LFS_DIR)/*.c)
OBJ := $(SRC:.c=.o)
DEP := $(SRC:.c=.d)
ASM := $(SRC:.c=.s)

ifdef DEBUG
override CFLAGS += -O0 -g3
else
override CFLAGS += -Os
endif
ifdef WORD
override CFLAGS += -m$(WORD)
endif
override CFLAGS += -I. -I$(LFS_DIR)
override CFLAGS += -std=c99 -Wall -pedantic
override CFLAGS += -D_FILE_OFFSET_BITS=64
override CFLAGS += -D_XOPEN_SOURCE=700
# enable multiversion support in littlefs
override CFLAGS += -DLFS_MULTIVERSION
# enable migrate support in littlefs
override CFLAGS += -DLFS_MIGRATE

ifeq ($(OS), Darwin)
override CFLAGS += -I /usr/local/include
override LFLAGS += -L /usr/local/lib
override LFLAGS += -Wl,-rpath,/usr/local/lib
override LFLAGS += -lfuse3
else
override LFLAGS += -lfuse
endif

ifeq ($(OS), FreeBSD)
override CFLAGS += -I /usr/local/include
override CFLAGS += -D __BSD_VISIBLE
override LFLAGS += -L /usr/local/lib
endif

all: $(TARGET)

asm: $(ASM)

size: $(OBJ)
	$(SIZE) -t $^

-include $(DEP)

$(TARGET): $(OBJ)
	$(CC) $(CFLAGS) $^ $(LFLAGS) -o $@

%.a: $(OBJ)
	$(AR) rcs $@ $^

%.o: %.c
	$(CC) -c -MMD $(CFLAGS) $< -o $@

%.s: %.c
	$(CC) -S $(CFLAGS) $< -o $@

lfs-v29:
	$(eval LFS29 := $(shell find $(HOME)/.cargo/registry/src -type d -path '*/littlefs2-sys-*/littlefs' 2>/dev/null | head -1))
	@test -n "$(LFS29)" || (echo "error: littlefs2-sys source not found in cargo registry"; exit 1)
	$(MAKE) clean LFS_DIR="$(LFS29)"
	$(MAKE) LFS_DIR="$(LFS29)"

clean:
	rm -f $(TARGET)
	rm -f $(OBJ)
	rm -f $(DEP)
	rm -f $(ASM)
