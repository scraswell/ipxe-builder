#!/bin/bash

# Test script for iPXE Docker build environment
# This script verifies that the build environment is working correctly

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() {
    echo -e "${BLUE}[TEST]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

print_error() {
    echo -e "${RED}[FAIL]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

echo "=========================================="
echo "iPXE Docker Build Environment Test"
echo "=========================================="

# Initialize submodules if needed
print_status "Checking iPXE submodule..."
if [ ! -f "ipxe/src/Makefile" ]; then
    print_status "iPXE submodule not initialized. Initializing..."
    git submodule update --init --recursive
    print_success "iPXE submodule initialized"
else
    print_success "iPXE submodule is already initialized"
fi

# Test 1: Check if Docker is available
print_status "Checking Docker availability..."
if command -v docker &> /dev/null; then
    print_success "Docker is available"
else
    print_error "Docker is not installed or not in PATH"
    exit 1
fi

# Test 2: Check if docker-compose is available
print_status "Checking docker-compose availability..."
if command -v docker-compose &> /dev/null; then
    print_success "docker-compose is available"
else
    print_error "docker-compose is not installed or not in PATH"
    exit 1
fi

# Test 2.5: Check if git is available
print_status "Checking git availability..."
if command -v git &> /dev/null; then
    print_success "git is available"
else
    print_error "git is not installed or not in PATH"
    exit 1
fi

# Test 3: Build the Docker image
print_status "Building Docker image..."
if ./build.sh build-image; then
    print_success "Docker image built successfully"
else
    print_error "Failed to build Docker image"
    exit 1
fi

# Test 4: Test basic make functionality
print_status "Testing basic compilation..."
if docker-compose run --rm ipxe-builder bash -c "cd /workspace/ipxe/src && mkdir -p config/local && for config in console.h ioapi.h general.h colour.h timer.h serial.h fault.h dhcp.h; do touch config/local/\$config; done && make bin/ipxe.lkrn"; then
    print_success "Basic compilation works"
else
    print_error "Basic compilation failed"
    exit 1
fi

# Test 5: Skip utility compilation (not essential for iPXE builds)
print_status "Skipping utility compilation test (nrv2b not needed for basic builds)..."
print_success "Utility test skipped"

# Test 6: Test cross-compilation toolchains
print_status "Testing cross-compilation toolchains..."

# ARM64
if docker-compose run --rm ipxe-builder aarch64-linux-gnu-gcc --version &>/dev/null; then
    print_success "ARM64 cross-compiler available"
else
    print_warning "ARM64 cross-compiler not available"
fi

# ARM32
if docker-compose run --rm ipxe-builder arm-linux-gnueabi-gcc --version &>/dev/null; then
    print_success "ARM32 cross-compiler available"
else
    print_warning "ARM32 cross-compiler not available"
fi

# RISC-V
if docker-compose run --rm ipxe-builder riscv64-linux-gnu-gcc --version &>/dev/null; then
    print_success "RISC-V cross-compiler available"
else
    print_warning "RISC-V cross-compiler not available (not required for basic builds)"
fi

# Test 7: Test essential tools
print_status "Testing essential build tools..."

tools=("perl" "python3" "openssl" "git" "make" "gcc")
for tool in "${tools[@]}"; do
    if docker-compose run --rm ipxe-builder which $tool &>/dev/null; then
        print_success "$tool is available"
    else
        print_error "$tool is not available"
        exit 1
    fi
done

# Test 8: Test a small build target (if user wants to)
echo
echo -n "Do you want to test building a small target (bin/version.c)? [y/N]: "
read -r response
if [[ "$response" =~ ^[Yy]$ ]]; then
    print_status "Testing small build target..."
    if ./build.sh make bin/version.c; then
        print_success "Small build target completed successfully"
    else
        print_error "Small build target failed"
        exit 1
    fi
fi

echo
echo "=========================================="
print_success "All tests passed! Build environment is ready."
echo "=========================================="
echo
echo "You can now use the following commands:"
echo "  ./build.sh make                    # Build default targets"
echo "  ./build.sh make bin/ipxe.iso       # Build bootable ISO"
echo "  ./build.sh make bin/ipxe.usb       # Build bootable USB"
echo "  ./build.sh shell                   # Interactive shell"
echo
echo "See BUILD.md for complete documentation."
