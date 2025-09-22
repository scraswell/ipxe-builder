#!/bin/bash

# iPXE Build Script for Docker
# This script provides convenient commands to build iPXE using Docker

set -e

DOCKER_IMAGE="ipxe-builder"
CONTAINER_NAME="ipxe-build-env"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Help function
show_help() {
    cat << EOF
iPXE Docker Build Script

Usage: $0 [COMMAND] [OPTIONS]

Commands:
  build-image    Build the Docker image for iPXE compilation
  shell          Start an interactive shell in the build container
  make [target]  Run make with the specified target (defaults to 'all')
  clean          Clean build artifacts
  distclean      Deep clean including Docker volumes
  help           Show this help message

Examples:
  $0 build-image                    # Build the Docker image
  $0 make                          # Build default targets
  $0 make bin/ipxe.iso             # Build ISO image
  $0 make bin/ipxe.usb             # Build USB image
  $0 make bin-x86_64-efi/ipxe.efi  # Build x86_64 EFI binary
  $0 shell                         # Interactive shell for debugging
  $0 clean                         # Clean build files

Cross-compilation examples:
  $0 make bin-arm32-efi/ipxe.efi   # ARM32 EFI
  $0 make bin-arm64-efi/ipxe.efi   # ARM64 EFI
  $0 make bin-riscv64-efi/ipxe.efi # RISC-V 64-bit EFI

Environment Variables:
  V=1            Enable verbose build output
  EXTRA_CFLAGS   Additional C compiler flags
  CROSS_COMPILE  Cross-compilation prefix

EOF
}

# Build Docker image
build_image() {
    print_status "Building iPXE build environment Docker image..."
    docker compose build
    print_success "Docker image built successfully"
}

# Start interactive shell
start_shell() {
    print_status "Starting interactive shell in build environment..."
    docker compose run --rm ipxe-builder /bin/bash
}

# Run make command
run_make() {
    local target="${1:-all}"
    local verbose="${V:-0}"
    
    print_status "Building iPXE target: $target"
    
    # Check if image exists
    if ! docker image inspect $DOCKER_IMAGE:latest >/dev/null 2>&1; then
        print_warning "Docker image not found. Building it first..."
        build_image
    fi
    
    # Run the build
    docker compose run --rm \
        -e V=$verbose \
        ipxe-builder \
        make $target
    
    print_success "Build completed for target: $target"
}

# Clean build artifacts
clean_build() {
    print_status "Cleaning build artifacts..."
    docker compose run --rm ipxe-builder make clean
    print_success "Build artifacts cleaned"
}

# Deep clean including Docker volumes
distclean() {
    print_status "Performing deep clean..."
    docker compose down -v
    docker volume rm -f ipxe_ipxe-build-cache 2>/dev/null || true
    docker compose run --rm ipxe-builder make clean
    print_success "Deep clean completed"
}

# Initialize git submodules if needed
init_submodules() {
    if [ ! -f "ipxe/src/Makefile" ]; then
        print_status "iPXE submodule not initialized. Initializing..."
        git submodule update --init --recursive
        print_success "iPXE submodule initialized"
    fi
}

# Check if Docker and docker compose are available
check_dependencies() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed or not in PATH"
        exit 1
    fi
    
    if ! command -v docker compose &> /dev/null; then
        print_error "docker compose is not installed or not in PATH"
        exit 1
    fi
    
    if ! command -v git &> /dev/null; then
        print_error "git is not installed or not in PATH"
        exit 1
    fi
}

# Main script logic
main() {
    check_dependencies
    init_submodules
    
    case "${1:-help}" in
        "build-image")
            build_image
            ;;
        "shell")
            start_shell
            ;;
        "make")
            shift
            run_make "$@"
            ;;
        "clean")
            clean_build
            ;;
        "distclean")
            distclean
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            print_error "Unknown command: $1"
            echo
            show_help
            exit 1
            ;;
    esac
}

# Run main function with all arguments
main "$@"
