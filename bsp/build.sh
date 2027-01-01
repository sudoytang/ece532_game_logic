#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=$PWD/build
mkdir -p "$out"
emb=${EMBEDDEDSW:-$out/embeddedsw}
hw=${GYRO_HW:-$PWD/../ece532_gyro_racer}
pin=5b3764e8eb42e543f411f6ec3ed31c7112c6e178
if [[ ! -d "$emb" ]]; then
    git clone --depth 1 -b xilinx-v2018.3 https://github.com/Xilinx/embeddedsw.git "$emb"
fi
[[ $(git -C "$emb" rev-parse HEAD) == "$pin" ]] || { echo "Unexpected embeddedsw revision"; exit 1; }
git submodule update --init memory/tlsf
ps2=$hw/ip_keyboard/axi_ps2_1.0/drivers/axi_ps2_v1_0/src
mb=$emb/lib/bsp/standalone/src/microblaze
common=$emb/lib/bsp/standalone/src/common
drv=$emb/XilinxProcessorIPLib/drivers
prefix=${CROSS_COMPILE:-microblazeel-elf-}
unset C_INCLUDE_PATH CPLUS_INCLUDE_PATH LIBRARY_PATH CPATH
# GCC 14.2 MicroBlaze peephole2 can erase FINT before an unrelated branch.
flags=(-mlittle-endian -mcpu=v10.0 -mhard-float -mxl-float-convert -mxl-float-sqrt
       -mno-xl-soft-mul -mno-xl-soft-div -mxl-multiply-high -mxl-barrel-shift
       -mxl-pattern-compare -O2 -fno-peephole2 -ffunction-sections -fdata-sections
       -DMICROBLAZE_EXCEPTIONS_G_H -fno-delete-null-pointer-checks -ffile-prefix-map="$PWD"=. -ffile-prefix-map="$emb"=embeddedsw -ffile-prefix-map="$hw"=hardware -I bsp -I "$mb" -I "$common" -I "$ps2"
       -I "$drv/intc/src" -I "$drv/tmrctr/src" -I "$drv/axidma/src" -I "$drv/axivdma/src")
sources=(bsp/{config.c,start.S,runtime.c} memory/tlsf/tlsf.c
         "$common"/{xil_assert,xil_printf,xil_sleepcommon}.c
         "$mb"/{xil_exception,xil_cache,microblaze_sleep,microblaze_interrupt_handler,microblaze_interrupts_g}.c
         "$mb"/microblaze_{enable_icache,enable_dcache,enable_interrupts,disable_interrupts,flush_dcache,flush_dcache_range,flush_cache_ext_range,invalidate_icache,invalidate_dcache}.S
         "$ps2"/axi_ps2{,_selftest,_g,_intr,_l,_sinit}.c
         "$drv"/intc/src/xintc{,_intr,_l,_options}.c
         "$drv"/tmrctr/src/xtmrctr{,_g,_intr,_l,_options,_sinit,_stats}.c
         "$drv"/axidma/src/xaxidma{,_bd,_bdring,_sinit}.c
         "$drv"/axivdma/src/xaxivdma{,_channel,_intr,_sinit}.c
         main.cc graphics/*/*.cpp memory/memory.cpp platform/microblaze/*.cpp)
objects=()
for src in "${sources[@]}"; do
    obj=$out/${src##*/}.o
    objects+=("$obj")
    case "$src" in
        *.cc|*.cpp) compiler=( "${prefix}g++" -include xil_printf.h -std=gnu++17 -fno-exceptions -fno-rtti -fno-use-cxa-atexit ) ;;
        *) compiler=( "${prefix}gcc" ) ;;
    esac
    "${compiler[@]}" "${flags[@]}" -c "$src" -o "$obj"
done
"${prefix}g++" -nostdlib -Wl,--gc-sections,-Map,"$out/game.map" -T lscript.ld \
    "${objects[@]}" -Wl,--start-group -lstdc++ -lm -lc -lgcc -Wl,--end-group -o "$out/game.elf"
python3 bsp/verify.py "$out/game.elf"
