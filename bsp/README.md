# Standalone MicroBlaze game build

From the game checkout root, with the hardware checkout alongside it:

```sh
# Only on the prepared ECE532 machine
source /workspace/.ece532/activate
./bsp/build.sh
```

Use Bash, Git, Python 3 and the GNU toolchain described below. The script
builds the game directly from source, initializes the pinned TLSF submodule,
fetches Xilinx drivers into the ignored build directory and checks their
commit. Use absolute paths in EMBEDDEDSW and GYRO_HW to select existing
checkouts. CROSS_COMPILE defaults to microblazeel-elf-. No Vivado, SDK
installation, generated SDK library or private header is required.

Outputs are build/game.elf and build/game.map. The final verifier uses
readelf and nm to check ELF32 little endian, entry at zero, physical load
ranges, interrupt handler, heap and stack below the TLSF pool. Use
`python3 bsp/verify.py build/game.elf` to repeat it.

## Reference revisions and licenses

* Game baseline 4aba71f2560497d546d63ce49ae0b4fa0bfaad24 plus these BSP
  changes. The TLSF submodule at deff9ab509341f264addbd3c8ada533678591905
  carries Matthew Conte's three-clause BSD terms.
* [Hardware](https://github.com/sudoytang/ece532_gyro_racer/tree/a3e00dc7222db076a869f5c39e03a392bf8ef45d)
  supplies the Digilent PS/2 driver in ip_keyboard/axi_ps2_1.0.
  Retain its BSD-3-Clause notices and reproduce them with distributed binaries.
* [Xilinx embeddedsw](https://github.com/Xilinx/embeddedsw/tree/5b3764e8eb42e543f411f6ec3ed31c7112c6e178)
  (xilinx-v2018.3) supplies standalone, INTC, timer, DMA and VDMA drivers.
  Preserve file notices including copyright, permissions, warranty disclaimer
  and restrictions on promotional use of the Xilinx name. xil_printf.c
  credits a public domain implementation. Its header lacks a separate
  grant. Review those files and bundled game assets before redistribution.
  No vendor sources or prebuilt libraries are copied into this repository.
* QEMU baseline 98f88efe8f07067667b8d9b1a5ce9551d34036c1 plus the
  nexys4ddr-gyro-racer machine in sudoytang/qemu-gyro-racer-platform.
  Run its local qemu-system-microblazeel with
  `-M nexys4ddr-gyro-racer -kernel build/game.elf -display none -serial stdio -monitor none`.

## Board and ABI

xparameters.h is a minimal reconstruction. The historical header confirms
BG device 0 / IRQ 3 and FG0 device 1 / IRQ 4. The final design adds one
simple MM2S audio DMA at 0x41e00000. Its device ID 0 is assigned here.
config.c defines the INTC and DMA tables against the pinned driver structs.
Timer and PS/2 tables come from their respective driver sources.

Use GNU C++17 without RTTI, C++ exceptions or __cxa_atexit. GCC targets
v10.0 with hard float, conversion, square root, multiply-high, divide,
barrel shift and pattern compare. The FPGA is v11.0. See build.sh for the
exact options. The compiler must preserve reads at address zero. The board
disables hardware exceptions, so skip the generic enabled-exception
template via its MICROBLAZE_EXCEPTIONS_G_H guard. Interrupts remain enabled
through the standalone interrupt handler. start.S provides the vectors,
stack and small-data bases. runtime.c clears BSS, invokes constructors
and supplies UART output and minimal Newlib hooks for a single bare-metal
process. No filesystem, process management or interactive stdin is provided.

## Rebuilding the toolchain

Tested on Debian 13 with GNU Binutils 2.44 (see the QEMU checkout's
tests/gyro-racer/README.md), GCC 14.2.0 and Newlib 4.5.0.20241231.
Install native GCC/G++, Make, flex, bison, m4, GMP, MPFR and MPC development
headers. Use clean, verified release sources unpacked into gcc/ and newlib/.
Use a fresh prefix containing the target Binutils. Run from the parent of
those source directories with no host C_INCLUDE_PATH or LIBRARY_PATH set:

```sh
set -e
export PATH="$PREFIX/bin:$PATH"
mkdir gb nb
cd gb
../gcc/configure --prefix="$PREFIX" --target=microblazeel-elf --with-newlib \
  --with-headers="$PWD/../newlib/newlib/libc/include" --enable-languages=c,c++ \
  --disable-multilib --disable-bootstrap --disable-nls --disable-libssp \
  --disable-libquadmath --disable-libgomp --disable-libatomic \
  --disable-libstdcxx-pch --disable-werror
make -j4 MAKEINFO=true all-gcc
make MAKEINFO=true install-gcc
make -j4 MAKEINFO=true all-target-libgcc
make MAKEINFO=true install-target-libgcc
cd ../nb
../newlib/configure --prefix="$PREFIX" --target=microblazeel-elf \
  --disable-multilib --disable-newlib-supplied-syscalls --disable-libgloss
make -j4 MAKEINFO=true
make MAKEINFO=true install
mv "$PREFIX/microblazeel-elf/sys-include" ../bootstrap-headers
cd ../gb
make -j4 MAKEINFO=true all-target-libstdc++-v3
make MAKEINFO=true install-target-libstdc++-v3
```

Moving the temporary headers aside lets GCC use the configured Newlib
headers, including long-double declarations. Debian's repacked gcc-14-source
omits manual contents. For that package only, if genhooks fails generating
tm.texi, mark the documentation target with `touch gcc/s-tm-texi` inside
gb/ and resume all-gcc. The compiler and target libraries still need to build.
