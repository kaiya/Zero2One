#!/bin/bash
# The vendored iflyMSC static library was packed with 4-byte alignment.
# Modern 64-bit linkers ignore those archive members unless they are 8-byte aligned.
set -euo pipefail

SRC_FRAMEWORK="${PROJECT_DIR}/lib/iflyMSC.framework"
DST_ROOT="${DERIVED_FILE_DIR}/realigned-lib"
DST_FRAMEWORK="${DST_ROOT}/iflyMSC.framework"
SRC_BINARY="${SRC_FRAMEWORK}/iflyMSC"
DST_BINARY="${DST_FRAMEWORK}/iflyMSC"

if [[ ! -f "${SRC_BINARY}" ]]; then
  echo "error: missing ${SRC_BINARY}" >&2
  exit 1
fi

mkdir -p "${DST_ROOT}"
rm -rf "${DST_FRAMEWORK}"
cp -R "${SRC_FRAMEWORK}" "${DST_FRAMEWORK}"

WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/iflymsc-realign.XXXXXX")"
cleanup() {
  rm -rf "${WORKDIR}"
}
trap cleanup EXIT

realign_slice() {
  local arch="$1"
  local src_slice="${WORKDIR}/iflyMSC-${arch}.a"
  local extract_dir="${WORKDIR}/extract-${arch}"
  local dst_slice="${WORKDIR}/iflyMSC-${arch}-fixed.a"

  /usr/bin/lipo "${SRC_BINARY}" -thin "${arch}" -output "${src_slice}"
  mkdir -p "${extract_dir}"
  (
    cd "${extract_dir}"
    /usr/bin/ar -x "${src_slice}"
    rm -f .SYMDEF* __.SYMDEF*
  )
  /usr/bin/libtool -static -o "${dst_slice}" "${extract_dir}"/*.o
}

# lipo -archs reports the misaligned 64-bit slices as empty, so read -info instead.
ARCHS_IN_LIB="$(/usr/bin/lipo -info "${SRC_BINARY}" | sed -e 's/.*are: //' -e 's/.*is architecture: //')"
FIXED_SLICES=()
for arch in ${ARCHS_IN_LIB}; do
  case "${arch}" in
    arm64|x86_64|arm64e)
      realign_slice "${arch}"
      FIXED_SLICES+=("${WORKDIR}/iflyMSC-${arch}-fixed.a")
      ;;
    *)
      /usr/bin/lipo "${SRC_BINARY}" -thin "${arch}" -output "${WORKDIR}/iflyMSC-${arch}.a"
      FIXED_SLICES+=("${WORKDIR}/iflyMSC-${arch}.a")
      ;;
  esac
done

/usr/bin/lipo -create "${FIXED_SLICES[@]}" -output "${DST_BINARY}"
echo "Realigned iflyMSC into ${DST_BINARY}"
