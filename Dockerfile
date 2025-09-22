# iPXE Build Container
# This container provides a complete build environment for iPXE
FROM --platform=linux/amd64 ubuntu:22.04

# Prevent interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install base build dependencies
RUN apt-get update && apt-get install -y \
    # Core build tools
    build-essential \
    gcc \
    g++ \
    make \
    binutils \
    # Cross-compilation toolchains
    gcc-arm-linux-gnueabi \
    gcc-aarch64-linux-gnu \
    # Utilities and scripting
    perl \
    python3 \
    python3-dev \
    git \
    openssl \
    # Text processing
    gawk \
    # Compression utilities
    gzip \
    xz-utils \
    # Bootloader creation tools
    isolinux \
    genisoimage \
    mtools \
    # Image manipulation
    qemu-utils \
    # Additional utilities that may be needed
    curl \
    wget \
    pkg-config \
    libc6-dev \
    zlib1g-dev \
    # Development libraries
    libssl-dev \
    liblzma-dev \
    libpcap-dev \
    # Optional: useful for debugging
    file \
    less \
    vim-tiny \
    && rm -rf /var/lib/apt/lists/*

# Try to install additional packages that might not be available in all repos/architectures
RUN apt-get update && ( \
    apt-get install -y syslinux-common || true; \
    apt-get install -y syslinux-efi || true; \
    apt-get install -y extlinux || true; \
    apt-get install -y libc6-dev-i386 || true; \
    ) && rm -rf /var/lib/apt/lists/*

# Try to install RISC-V toolchain (may not be available in all Ubuntu versions)
RUN apt-get update && apt-get install -y \
    gcc-riscv64-linux-gnu \
    || echo "RISC-V toolchain not available in this Ubuntu version" && rm -rf /var/lib/apt/lists/*

# Set up python symlink for compatibility
RUN ln -sf /usr/bin/python3 /usr/bin/python

# Create a non-root user for building
RUN useradd -m -s /bin/bash builder && \
    echo "builder ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Set working directory
WORKDIR /workspace

# Copy the source code (when building)
# Note: This step should be done by the user when running the container
# COPY . /workspace/

# Switch to non-root user
USER builder

# Set up environment variables for cross compilation
ENV CROSS_COMPILE_ARM=arm-linux-gnueabi-
ENV CROSS_COMPILE_ARM64=aarch64-linux-gnu-
ENV CROSS_COMPILE_RISCV64=riscv64-linux-gnu-

# Default command
CMD ["/bin/bash"]
