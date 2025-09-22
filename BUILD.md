# iPXE Docker Build Environment

This directory contains a complete Docker-based build environment for iPXE that provides all necessary dependencies and cross-compilation toolchains.

## Quick Start

**Note:** This project uses iPXE as a git submodule. The build scripts will automatically initialize the submodule if needed.

1. **Build the Docker image:**
   ```bash
   ./build.sh build-image
   ```

2. **Build iPXE (default targets):**
   ```bash
   ./build.sh make
   ```

3. **Build specific targets:**
   ```bash
   ./build.sh make bin/ipxe.iso      # Bootable ISO
   ./build.sh make bin/ipxe.usb      # Bootable USB image
   ./build.sh make bin/ipxe.pxe      # PXE network boot
   ```

## Build Script Usage

The `build.sh` script provides convenient commands:

```bash
./build.sh build-image              # Build Docker image
./build.sh make [target]            # Build specific target
./build.sh shell                    # Interactive shell
./build.sh clean                    # Clean build files
./build.sh distclean               # Deep clean + Docker volumes
./build.sh help                    # Show help
```

## Common Build Targets

### Standard PC (x86/x86_64)
```bash
./build.sh make bin/ipxe.iso        # Bootable CD/DVD ISO
./build.sh make bin/ipxe.usb        # Bootable USB image
./build.sh make bin/ipxe.dsk        # Floppy disk image
./build.sh make bin/ipxe.lkrn       # Linux kernel format
./build.sh make bin/ipxe.pxe        # PXE network boot
./build.sh make bin/undionly.kpxe   # UNDI-only PXE (smaller)
```

### EFI Targets
```bash
./build.sh make bin-i386-efi/ipxe.efi      # 32-bit EFI
./build.sh make bin-x86_64-efi/ipxe.efi    # 64-bit EFI
./build.sh make bin-arm32-efi/ipxe.efi     # ARM 32-bit EFI
./build.sh make bin-arm64-efi/ipxe.efi     # ARM 64-bit EFI
./build.sh make bin-riscv64-efi/ipxe.efi   # RISC-V 64-bit EFI
```

### Network Card ROMs
```bash
./build.sh make bin/rtl8139.rom     # Realtek RTL8139
./build.sh make bin/8086100e.mrom   # Intel e1000
./build.sh make bin/80861209.rom    # Intel e100
```

## Cross-Compilation Support

The container includes cross-compilation toolchains for:
- **ARM32**: `arm-linux-gnueabi-gcc`
- **ARM64**: `aarch64-linux-gnu-gcc`  
- **RISC-V 64**: `riscv64-linux-gnu-gcc` (if available in Ubuntu repos)

### Cross-compilation Examples
```bash
# ARM 64-bit EFI binary
./build.sh make bin-arm64-efi/ipxe.efi

# ARM 32-bit targets
./build.sh make bin-arm32-efi/ipxe.efi

# RISC-V 64-bit
./build.sh make bin-riscv64-efi/ipxe.efi
```

## Advanced Usage

### Interactive Development
Start an interactive shell for debugging or manual builds:
```bash
./build.sh shell
```

Inside the container:
```bash
cd /workspace/ipxe/src
make bin/ipxe.iso
make bin-x86_64-efi/ipxe.efi
```

### Verbose Output
Enable verbose build output:
```bash
V=1 ./build.sh make bin/ipxe.iso
```

### Custom Build Options
You can customize the build by editing files in `ipxe/src/config/local/` before building:

```bash
./build.sh shell
mkdir -p /workspace/ipxe/src/config/local
echo '#define DOWNLOAD_PROTO_HTTP' > /workspace/ipxe/src/config/local/general.h
make bin/ipxe.iso
```

### Build with Docker Compose Directly
You can also use docker-compose directly:
```bash
# Build the image
docker-compose build

# Run a build
docker-compose run --rm ipxe-builder make bin/ipxe.iso

# Interactive shell
docker-compose run --rm ipxe-builder bash
```

## Container Contents

The Docker container includes:

### Core Build Tools
- GCC toolchain (gcc, g++, make, binutils)
- Cross-compilation toolchains for ARM32, ARM64, RISC-V64
- Development libraries (libc6-dev, libssl-dev, zlib1g-dev)

### iPXE-Specific Tools
- Perl (for build scripts)
- Python 3 (for utilities)
- OpenSSL (for cryptographic operations)
- Git (for version information)

### Bootable Image Creation
- Syslinux/Isolinux (for bootable images)
- genisoimage (for ISO creation)
- mtools (for FAT filesystem manipulation)
- qemu-utils (for disk image conversion)

## Build Artifacts

Built files are stored in architecture-specific directories under `ipxe/src/bin/`:
- `bin/` - Default architecture (usually x86)
- `bin-x86_64-pcbios/` - x86_64 PC BIOS
- `bin-x86_64-efi/` - x86_64 EFI
- `bin-i386-efi/` - i386 EFI
- `bin-arm32-efi/` - ARM 32-bit EFI
- `bin-arm64-efi/` - ARM 64-bit EFI
- `bin-riscv64-efi/` - RISC-V 64-bit EFI

## Troubleshooting

### Container Issues
```bash
# Rebuild the image from scratch
docker-compose build --no-cache

# Remove all containers and volumes
./build.sh distclean
```

### Build Issues
```bash
# Clean and rebuild
./build.sh clean
./build.sh make

# Check available targets
./build.sh shell
make help
```

### Permission Issues
The container runs as user `builder` (non-root) with sudo access. Files are created with the container user's permissions.

### Missing Cross-Compilation Toolchains
Some toolchains (like RISC-V) may not be available in all Ubuntu versions:
```bash
# Check available toolchains
./build.sh shell
which arm-linux-gnueabi-gcc     # ARM32
which aarch64-linux-gnu-gcc     # ARM64  
which riscv64-linux-gnu-gcc     # RISC-V (may not be available)
```

If you need RISC-V support and it's not available, you can manually install it in the container or use a different base image.

## Performance Tips

1. **Use build cache**: The Docker setup includes a persistent volume for build artifacts
2. **Parallel builds**: Use `make -j$(nproc)` for faster builds on multi-core systems
3. **Incremental builds**: Only changed files are recompiled on subsequent builds

## Integration with CI/CD

This Docker setup can be easily integrated into CI/CD pipelines:

```yaml
# GitHub Actions example
- name: Build iPXE
  run: |
    ./build.sh build-image
    ./build.sh make bin/ipxe.iso
    ./build.sh make bin-x86_64-efi/ipxe.efi
```

## References

- [iPXE Official Documentation](https://ipxe.org/docs)
- [iPXE Build System](https://ipxe.org/build)
- [iPXE Cross Compilation](https://ipxe.org/cross_compile)
