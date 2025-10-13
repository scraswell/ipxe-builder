# iPXE Multi-Architecture Build Makefile
# This Makefile builds iPXE for all supported architectures and platforms

# Docker configuration
DOCKER_IMAGE := ipxe-builder
DIST_DIR := dist

# Export user and group IDs for docker-compose
export USER_ID := $(shell id -u)
export GROUP_ID := $(shell id -g)

# Available architectures and their compatible platforms
# Based on iPXE source tree and GitHub workflows
X86_TARGETS := \
	bin/ipxe.iso \
	bin/ipxe.usb \
	bin/ipxe.dsk \
	bin/ipxe.lkrn \
	bin/ipxe.pxe \
	bin/undionly.kpxe \
	bin/ipxe.efi

X86_64_TARGETS := \
	bin-x86_64-pcbios/ipxe.iso \
	bin-x86_64-pcbios/ipxe.usb \
	bin-x86_64-pcbios/ipxe.lkrn \
	bin-x86_64-pcbios/ipxe.pxe \
	bin-x86_64-efi/ipxe.efi \
	bin-x86_64-efi/ipxe.iso \
	bin-x86_64-efi/ipxe.usb

I386_TARGETS := \
	bin-i386-efi/ipxe.efi \
	bin-i386-efi/ipxe.iso \
	bin-i386-efi/ipxe.usb

ARM32_TARGETS := \
	bin-arm32-efi/ipxe.efi \
	bin-arm32-efi/ipxe.iso \
	bin-arm32-efi/ipxe.usb

ARM64_TARGETS := \
	bin-arm64-efi/ipxe.efi \
	bin-arm64-efi/ipxe.iso \
	bin-arm64-efi/ipxe.usb

RISCV32_TARGETS := \
	bin-riscv32-efi/ipxe.efi \
	bin-riscv32-sbi/ipxe.lkrn

RISCV64_TARGETS := \
	bin-riscv64-efi/ipxe.efi \
	bin-riscv64-sbi/ipxe.lkrn

LOONG64_TARGETS := \
	bin-loong64-efi/ipxe.efi

# All targets combined
ALL_TARGETS := $(X86_TARGETS) $(X86_64_TARGETS) $(I386_TARGETS) $(ARM32_TARGETS) $(ARM64_TARGETS) $(RISCV32_TARGETS) $(RISCV64_TARGETS) $(LOONG64_TARGETS)

# Colors for output
GREEN := \033[0;32m
BLUE := \033[0;34m
YELLOW := \033[1;33m
RED := \033[0;31m
NC := \033[0m

# Default target - show help
.DEFAULT_GOAL := help

# Build everything
.PHONY: all
all: init-submodules build-image build-all copy-artifacts

# Initialize git submodules if needed
.PHONY: init-submodules
init-submodules:
	@echo -e "$(BLUE)[INFO]$(NC) Checking iPXE submodule..."
	@if [ ! -f "ipxe/src/Makefile" ]; then \
		echo -e "$(BLUE)[INFO]$(NC) iPXE submodule not initialized. Initializing..."; \
		git submodule update --init --recursive; \
		echo -e "$(GREEN)[SUCCESS]$(NC) iPXE submodule initialized"; \
	else \
		echo -e "$(GREEN)[SUCCESS]$(NC) iPXE submodule is already initialized"; \
	fi

# Build Docker image
.PHONY: build-image
build-image:
	@echo -e "$(BLUE)[INFO]$(NC) Building iPXE build environment Docker image..."
	@docker compose build
	@echo -e "$(GREEN)[SUCCESS]$(NC) Docker image built successfully"

# Create dist directory with correct permissions
.PHONY: create-dist-dir
create-dist-dir:
	@mkdir -p $(DIST_DIR)

# Generic build function
# Usage: $(call build-arch,ARCH_NAME,TARGETS_LIST,CROSS_COMPILE_PREFIX)
define build-arch
	@echo -e "$(BLUE)[INFO]$(NC) Building $(1) targets..."
	@for target in $(2); do \
		echo -e "$(BLUE)[INFO]$(NC) Building $$target"; \
		docker compose run --rm $(if $(3),-e CROSS_COMPILE=$(3)) ipxe-builder bash -c "cd /workspace/ipxe/src && make $$target" || \
		echo -e "$(YELLOW)[WARNING]$(NC) Failed to build $$target (may not be supported)"; \
	done
	@echo -e "$(GREEN)[SUCCESS]$(NC) $(1) build completed"
endef

# Build all targets for all architectures
.PHONY: build-all
build-all: build-x86 build-x86_64 build-i386 build-arm32 build-arm64 build-riscv32 build-riscv64 build-loong64

# Architecture-specific build targets
.PHONY: build-x86
build-x86:
	$(call build-arch,x86,$(X86_TARGETS),)

.PHONY: build-x86_64
build-x86_64:
	$(call build-arch,x86_64,$(X86_64_TARGETS),)

.PHONY: build-i386
build-i386:
	$(call build-arch,i386,$(I386_TARGETS),)

.PHONY: build-arm32
build-arm32:
	$(call build-arch,ARM32,$(ARM32_TARGETS),arm-linux-gnueabi-)

.PHONY: build-arm64
build-arm64:
	$(call build-arch,ARM64,$(ARM64_TARGETS),aarch64-linux-gnu-)

.PHONY: build-riscv32
build-riscv32:
	$(call build-arch,RISC-V 32-bit,$(RISCV32_TARGETS),riscv64-linux-gnu-)

.PHONY: build-riscv64
build-riscv64:
	$(call build-arch,RISC-V 64-bit,$(RISCV64_TARGETS),riscv64-linux-gnu-)

.PHONY: build-loong64
build-loong64:
	$(call build-arch,LoongArch 64-bit,$(LOONG64_TARGETS),)

# Copy build artifacts to dist directory organized by architecture
.PHONY: copy-artifacts
copy-artifacts: create-dist-dir
	@echo -e "$(BLUE)[INFO]$(NC) Copying build artifacts to $(DIST_DIR) organized by architecture..."
	@# Copy x86 (default) artifacts
	@if [ -d "ipxe/src/bin" ]; then \
		mkdir -p $(DIST_DIR)/x86 2>/dev/null || true; \
		count=0; \
		for ext in efi iso usb lkrn pxe kpxe dsk; do \
			for file in ipxe/src/bin/*.$$ext; do \
				[ -f "$$file" ] && cp "$$file" $(DIST_DIR)/x86/ && \
				echo -e "$(GREEN)[COPIED]$(NC) $$file → $(DIST_DIR)/x86/" && count=$$((count+1)); \
			done; \
		done; \
		[ $$count -eq 0 ] && rmdir $(DIST_DIR)/x86 2>/dev/null || true; \
	fi
	@# Copy architecture-specific artifacts
	@for arch_dir in ipxe/src/bin-*; do \
		[ -d "$$arch_dir" ] || continue; \
		arch_name=$$(basename "$$arch_dir" | sed 's/^bin-//'); \
		mkdir -p $(DIST_DIR)/$$arch_name 2>/dev/null || true; \
		count=0; \
		for ext in efi iso usb lkrn pxe kpxe dsk linux; do \
			for file in "$$arch_dir"/*.$$ext; do \
				[ -f "$$file" ] && cp "$$file" $(DIST_DIR)/$$arch_name/ && \
				echo -e "$(GREEN)[COPIED]$(NC) $$file → $(DIST_DIR)/$$arch_name/" && count=$$((count+1)); \
			done; \
		done; \
		[ $$count -eq 0 ] && rmdir $(DIST_DIR)/$$arch_name 2>/dev/null || true; \
	done
	@echo -e "$(GREEN)[SUCCESS]$(NC) Build artifacts organized by architecture in $(DIST_DIR)/"

# Clean build artifacts
.PHONY: clean
clean:
	@echo -e "$(BLUE)[INFO]$(NC) Cleaning build artifacts..."
	@docker compose run --rm ipxe-builder bash -c "cd /workspace/ipxe/src && make clean" || echo -e "$(YELLOW)[WARNING]$(NC) Could not clean inside container"
	@if [ -d "$(DIST_DIR)" ]; then \
		rm -rf $(DIST_DIR)/* $(DIST_DIR)/.[^.]* 2>/dev/null || true; \
		echo -e "$(GREEN)[SUCCESS]$(NC) Cleaned contents of $(DIST_DIR)/"; \
	else \
		mkdir -p $(DIST_DIR); \
		echo -e "$(GREEN)[SUCCESS]$(NC) Created empty $(DIST_DIR)/"; \
	fi
	@echo -e "$(GREEN)[SUCCESS]$(NC) Build artifacts cleaned"

# Deep clean including Docker volumes and images
.PHONY: distclean
distclean:
	@echo -e "$(BLUE)[INFO]$(NC) Performing deep clean..."
	@docker compose down -v
	@docker volume rm -f ipxe_ipxe-build-cache 2>/dev/null || true
	@docker compose run --rm ipxe-builder bash -c "cd /workspace/ipxe/src && make clean" 2>/dev/null || true
	@rm -rf $(DIST_DIR)
	@echo -e "$(GREEN)[SUCCESS]$(NC) Deep clean completed"

# Individual architecture targets for convenience
.PHONY: x86 x86_64 i386 arm32 arm64 riscv32 riscv64 loong64
x86: init-submodules build-image build-x86 copy-artifacts
x86_64: init-submodules build-image build-x86_64 copy-artifacts
i386: init-submodules build-image build-i386 copy-artifacts
arm32: init-submodules build-image build-arm32 copy-artifacts
arm64: init-submodules build-image build-arm64 copy-artifacts
riscv32: init-submodules build-image build-riscv32 copy-artifacts
riscv64: init-submodules build-image build-riscv64 copy-artifacts
loong64: init-submodules build-image build-loong64 copy-artifacts

# Test build environment
.PHONY: test
test:
	@echo -e "$(BLUE)[INFO]$(NC) Running build environment tests..."
	@./test-build.sh

# Interactive shell for debugging
.PHONY: shell
shell: init-submodules build-image
	@echo -e "$(BLUE)[INFO]$(NC) Starting interactive shell..."
	@docker compose run --rm ipxe-builder /bin/bash

# Show help (default target)
.PHONY: help
help:
	@printf "\n"
	@printf "$(YELLOW)=====================================$(NC)\n"
	@printf "$(YELLOW)iPXE Multi-Architecture Build System$(NC)\n"
	@printf "$(YELLOW)=====================================$(NC)\n\n"
	@printf "$(BLUE)MAIN TARGETS:$(NC)\n"
	@printf "  all              Build iPXE for all supported architectures\n"
	@printf "  clean            Remove build artifacts from ipxe/src and dist/\n"
	@printf "  distclean        Deep clean including Docker volumes and containers\n\n"
	@printf "$(BLUE)ARCHITECTURE-SPECIFIC BUILDS:$(NC)\n"
	@printf "  x86              Build x86 targets (ISO, USB, PXE, DSK, KPXE)\n"
	@printf "  x86_64           Build x86_64 targets (PCBIOS + EFI variants)\n"
	@printf "  i386             Build i386 EFI targets\n"
	@printf "  arm32            Build ARM 32-bit EFI targets\n"
	@printf "  arm64            Build ARM 64-bit EFI targets\n"
	@printf "  riscv32          Build RISC-V 32-bit targets (EFI + SBI)\n"
	@printf "  riscv64          Build RISC-V 64-bit targets (EFI + SBI)\n"
	@printf "  loong64          Build LoongArch 64-bit EFI targets\n\n"
	@printf "$(BLUE)DEVELOPMENT & MAINTENANCE:$(NC)\n"
	@printf "  build-image      Build the Docker container image\n"
	@printf "  copy-artifacts   Copy build artifacts to $(DIST_DIR)/ organized by architecture\n"
	@printf "  init-submodules  Initialize iPXE git submodule\n"
	@printf "  test             Run build environment tests\n"
	@printf "  shell            Start interactive development shell\n"
	@printf "  help             Show this help message\n\n"
	@printf "$(BLUE)QUICK START:$(NC)\n"
	@printf "  make all         # Build everything (recommended for first run)\n"
	@printf "  make x86_64      # Build only x86_64 targets\n"
	@printf "  make test        # Test build environment\n"
	@printf "  make shell       # Interactive development shell\n\n"
	@printf "$(BLUE)OUTPUT:$(NC)\n"
	@printf "  Build artifacts are organized by architecture in: $(DIST_DIR)/\n"
	@printf "  Directory structure: $(DIST_DIR)/<architecture>/<binary>\n"
	@printf "  Supported formats: .iso, .usb, .efi, .pxe, .lkrn, .kpxe, .dsk\n\n"
	@printf "$(YELLOW)NOTE:$(NC) iPXE submodule will be automatically initialized if needed.\n"
	@printf "$(YELLOW)TIP:$(NC)  For custom builds, use: ./build.sh make <target>\n"
	@printf "$(YELLOW)TIP:$(NC)  To override user/group: USER_ID=1001 GROUP_ID=1001 make <target>\n"
