#!/usr/bin/env bash
# Bootstrap the bare-metal toolchain from Debian 13 source packages.
set -euo pipefail
prefix=${1:?Provide an absolute installation prefix}
[[ $prefix == /* ]]
export PATH="$prefix/bin:$PATH"
export MAKEINFO=true
target=microblazeel-elf
jobs=${JOBS:-$(nproc)}
work=$(mktemp -d)
cd "$work"
mkdir binutils gcc newlib bb gb nb
tar xf /usr/src/binutils/binutils-2.44.tar.xz -C binutils --strip-components=1
tar xf /usr/src/gcc-14/gcc-14.2.0-dfsg.tar.xz -C gcc --strip-components=1
tar xf /usr/src/newlib/newlib-4.5.0.20241231.tar.xz -C newlib --strip-components=1
common=(--prefix="$prefix" --target="$target" --disable-multilib --disable-nls)
cd bb
../binutils/configure "${common[@]}" --disable-gdb --disable-sim --disable-gprof \
  --disable-gprofng --disable-libctf --disable-werror
make -j"$jobs" all-gas all-ld all-binutils
make install-gas install-ld install-binutils
cd ../gb
# Debian strips the manual content needed by genhooks. Skip only that manual.
sed -i 's/^s-tm-texi:/disabled-tm-manual:/' ../gcc/gcc/Makefile.in
touch ../gcc/gcc/s-tm-texi
../gcc/configure "${common[@]}" --with-newlib --enable-languages=c,c++ \
  --with-headers="$work/newlib/newlib/libc/include" --disable-bootstrap \
  --disable-libssp --disable-libquadmath --disable-libgomp --disable-libatomic \
  --disable-libstdcxx-pch --disable-werror
mkdir -p gcc
touch gcc/s-tm-texi
make -j"$jobs" all-gcc
make install-gcc
make -j"$jobs" all-target-libgcc
make install-target-libgcc
cd ../nb
../newlib/configure "${common[@]}" --disable-newlib-supplied-syscalls --disable-libgloss
make -j"$jobs"
make install
mv "$prefix/$target/sys-include" ../bootstrap-headers
cd ../gb
make -j"$jobs" all-target-libstdc++-v3
make install-target-libstdc++-v3
mkdir -p "$prefix/notices"
cp ../gcc/COPYING{3,.RUNTIME} ../newlib/COPYING.NEWLIB "$prefix/notices/"
