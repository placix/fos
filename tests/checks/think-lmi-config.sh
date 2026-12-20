#!/bin/bash
#
# FOGProject/fogproject#3137: FOS runs without loadable modules.
# Check the committed x86 configs, and with -b require both post-Kconfig
# build configs as well. A requested built-config check must not silently skip.
# --configs <dir> allows red-proof fixtures for the committed-config check.

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$HERE/../.."
configDir="$REPO/configs"
checkBuilt=0

usage() {
    echo "usage: $0 [-b] [--configs <dir>]" >&2
    exit 2
}

while [[ $# -gt 0 ]]; do
    case $1 in
        -b)
            checkBuilt=1
            shift
            ;;
        --configs)
            [[ $# -ge 2 && -n $2 ]] || usage
            configDir="$2"
            shift 2
            ;;
        *)
            usage
            ;;
    esac
done

required=(
    CONFIG_ACPI=y
    CONFIG_DMI=y
    CONFIG_SYSFS=y
    CONFIG_X86_PLATFORM_DEVICES=y
    CONFIG_ACPI_WMI=y
    CONFIG_THINKPAD_LMI=y
    CONFIG_FW_ATTR_CLASS=y
    '# CONFIG_MODULES is not set'
    '# CONFIG_WMI_BMOF is not set'
)
fails=0

checkConfig() {
    local file="$1" sym
    if [[ ! -f $file ]]; then
        echo "FAIL [$file] file not found"
        fails=$((fails + 1))
        return
    fi
    for sym in "${required[@]}"; do
        if ! grep -qxF "$sym" "$file"; then
            echo "FAIL [$file] missing: $sym"
            fails=$((fails + 1))
        fi
    done
    echo "  checked $file"
}

for arch in x64 x86; do
    checkConfig "$configDir/kernel${arch}.config"
    if [[ $checkBuilt -eq 1 ]]; then
        checkConfig "$REPO/kernelsource${arch}/.config"
    fi
done

if [[ $fails -ne 0 ]]; then
    echo "FAILED: $fails Lenovo WMI config problem(s)"
    exit 1
fi
echo "PASS: both x86 configs build in the Lenovo WMI stack"
