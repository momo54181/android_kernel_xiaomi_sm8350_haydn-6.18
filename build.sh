#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail
cd "$(dirname "$0")"
src=$PWD
export PATH="${TOOLCHAIN_BIN:-/run/media/momo5418/Data/Android/kernel/kernel_workspace/clang-aosp/bin}:$PATH"
out=${OUT_DIR:-/run/media/momo5418/Data/Android/kernel/haydn-modular}
stock=${CLEAN_BOOT:-$src/../../refs/haydn-v2-clean/boot_a-haydn-v2-clean.img}
vendor=${VENDOR_BOOT:-/run/media/momo5418/Data-ext4/haydn-gki-618/r3/vendor_boot_a-original.img}
[[ $out = /* && $out != / && -f $stock && -f $vendor ]] || exit 2
mkdir -p "$out/core"
out=$(realpath "$out")
rev=$(git rev-parse HEAD)
# Keep the board release free of build labels. Do not override compiler metadata.
args=(ARCH=arm64 LLVM=1 LLVM_IAS=1 KBUILD_GENDWARFKSYMS_STABLE=1 LOCALVERSION="-g${rev:0:12}")
core=(make "${args[@]}" O="$out/core")
jobs=${JOBS:-7}
groups=(
    'drivers/media/rc/xiaomi IR_SPI'
    'drivers/nfc/qti NFC_QTI_I2C'
    'drivers/input/fingerprint/xiaomi_fp FINGERPRINT_XIAOMI_FP'
    'drivers/input/fingerprint/fpc_tee FINGERPRINT_FPC_TEE'
    'drivers/input/misc/aw8697_haptic INPUT_AW8697_HAPTIC'
    'drivers/hwmon SENSORS_QTI_AMOLED_ECM'
    'drivers/leds LEDS_QTI_TRI_LED LEDS_QPNP_VIBRATOR_LDO'
    'drivers/bluetooth MSM_BT_POWER BTFM_SLIM'
)
echo "Output: $out"
"${core[@]}" haydn_defconfig
"${core[@]}" haydn_vendor.config
skip=()
for group in "${groups[@]}"; do
    read -ra fields <<< "$group"
    for key in "${fields[@]:1}"; do
        [[ $(scripts/config --file "$out/core/.config" -s "$key") == m ]] || { echo "$key must be modular"; exit 1; }
        skip+=("CONFIG_$key=n")
    done
done
"${core[@]}" -j"$jobs" headers
"${core[@]}" -j"$jobs" "${skip[@]}" Image.gz modules
run=$(mktemp -d "$out/run.XXXXXXXX")
echo "Module build: $run"
for group in "${groups[@]}"; do
    read -ra fields <<< "$group"
    path=${fields[0]}
    make -C "$out/core" "${args[@]}" -j"$jobs" M="$src/$path" MO="$run/vendor/$path" modules
done
# The packer rejects missing, extra, duplicate or dependency-inverted entries.
printf '%s\n' ir-spi.ko nfc_i2c.ko xiaomifp.ko fpc1020_tee.ko aw8697-haptic.ko \
    qti_amoled_ecm.ko leds-qti-tri-led.ko leds-qpnp-vibrator-ldo.ko \
    btpower.ko bt_fm_slim.ko > "$run/vendor/load.order"
python3 -B scripts/haydn/pack.py "$out/core" "$stock" "$vendor" "$run/dist" "$run/vendor"
echo "Verified image pair: $run/dist"
