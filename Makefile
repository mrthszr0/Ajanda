#---------------------------------------------------------------------------------
# Habit3DS — Dual-Target Makefile (Nintendo 3DS .3dsx/.cia + Host `make test`)
#---------------------------------------------------------------------------------
.SUFFIXES:

HOST_CXX      ?= g++
HOST_CXXFLAGS := -std=c++17 -Wall -Wextra -Werror -pedantic -O2 -Isource
TEST_BIN      := build_host/test_core

ifeq ($(filter test test-clean,$(MAKECMDGOALS)),$(MAKECMDGOALS))
ifneq ($(MAKECMDGOALS),)

.PHONY: test test-clean

test:
	@mkdir -p build_host
	$(HOST_CXX) $(HOST_CXXFLAGS) tests/test_core.cpp source/storage/storage.cpp -o $(TEST_BIN)
	./$(TEST_BIN)

test-clean:
	@rm -rf build_host

endif
else

ifeq ($(strip $(DEVKITARM)),)
$(error "DEVKITARM tanimli degil. 3DS derlemesi icin DEVKITARM ayarlayin veya masaustu testleri icin 'make test' calistirin.")
endif

TOPDIR ?= $(CURDIR)
include $(DEVKITARM)/3ds_rules

TARGET          := Habit3DS
BUILD           := build
SOURCES         := source source/core source/storage source/input source/ui source/audio
DATA            := data
GRAPHICS        := gfx
INCLUDES        := source include
ROMFS           := romfs

APP_TITLE       := Habit3DS
APP_DESCRIPTION := Aliskanlik, Ajanda ve Not Defteri
APP_AUTHOR      := Habit3DS
ICON            := assets/icon.png

ARCH            := -march=armv6k -mtune=mpcore -mfloat-abi=hard -mtp=soft

CFLAGS          := -g -Wall -Wextra -O2 -mword-relocations -ffunction-sections $(ARCH)
CFLAGS          += $(INCLUDE) -D__3DS__
CXXFLAGS        := $(CFLAGS) -std=gnu++17 -fno-rtti -fno-exceptions
ASFLAGS         := -g $(ARCH)
LDFLAGS         := -specs=3dsx.specs -g $(ARCH) -Wl,-Map,$(notdir $*.map)

LIBS            := -lcitro2d -lcitro3d -lctru -lm
LIBDIRS         := $(CTRULIB) $(PORTLIBS)

ifneq ($(BUILD),$(notdir $(CURDIR)))

export OUTPUT   := $(CURDIR)/$(TARGET)
export TOPDIR   := $(CURDIR)
export VPATH    := $(foreach dir,$(SOURCES),$(CURDIR)/$(dir)) \
                   $(foreach dir,$(DATA),$(CURDIR)/$(dir)) \
                   $(foreach dir,$(GRAPHICS),$(CURDIR)/$(dir))
export DEPSDIR  := $(CURDIR)/$(BUILD)

CFILES          := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.c)))
CPPFILES        := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.cpp)))
SFILES          := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(dir)/*.s)))
GFXFILES        := $(foreach dir,$(GRAPHICS),$(notdir $(wildcard $(dir)/*.t3s)))

export LD       := $(CXX)
export OFILES_BIN := $(addsuffix .o,$(subst .,_,$(GFXFILES:.t3s=.t3x)))
export OFILES_SOURCES := $(CPPFILES:.cpp=.o) $(CFILES:.c=.o) $(SFILES:.s=.o)
export OFILES   := $(OFILES_BIN) $(OFILES_SOURCES)
export HFILES   := $(addsuffix .h,$(subst .,_,$(GFXFILES:.t3s=.t3x)))
export INCLUDE  := $(foreach dir,$(INCLUDES),-I$(CURDIR)/$(dir)) \
                   $(foreach dir,$(LIBDIRS),-I$(dir)/include) \
                   -I$(CURDIR)/$(BUILD)
export LIBPATHS := $(foreach dir,$(LIBDIRS),-L$(dir)/lib)

ifneq ($(wildcard $(TOPDIR)/$(ICON)),)
	export APP_ICON := $(TOPDIR)/$(ICON)
endif
ifneq ($(ROMFS),)
	export _3DSXFLAGS += --romfs=$(CURDIR)/$(ROMFS)
endif

export _3DSXDEPS := $(if $(NO_SMDH),,$(OUTPUT).smdh)
export _3DSXFLAGS += $(if $(NO_SMDH),,--smdh=$(OUTPUT).smdh)

.PHONY: $(BUILD) clean all test test-clean

all: $(BUILD)

$(BUILD):
	@[ -d $@ ] || mkdir -p $@
	@$(MAKE) --no-print-directory -C $(BUILD) -f $(CURDIR)/Makefile

clean:
	@echo clean ...
	@rm -fr $(BUILD) build_host $(TARGET).3dsx $(OUTPUT).smdh $(TARGET).elf $(TARGET).cia

test:
	@mkdir -p build_host
	$(HOST_CXX) $(HOST_CXXFLAGS) tests/test_core.cpp source/storage/storage.cpp -o $(TEST_BIN)
	./$(TEST_BIN)

test-clean:
	@rm -rf build_host

else

DEPENDS := $(OFILES_SOURCES:.o=.d)

$(OUTPUT).3dsx : $(OUTPUT).elf $(_3DSXDEPS)
$(OFILES_SOURCES) : $(HFILES)
$(OUTPUT).elf  : $(OFILES)

%.t3x : %.t3s
	@echo $(notdir $<)
	@tex3ds -i $< -o $@

%_t3x.o %_t3x.h : %.t3x
	@echo $(notdir $<)
	@$(bin2o)

-include $(DEPENDS)

endif
endif
