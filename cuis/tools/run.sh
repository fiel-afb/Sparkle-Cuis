#!/usr/bin/env bash
# run.sh <script.st> [timeout_s] -- runs <script> headless on a Cuis image, after tools/harness.st.
# Environment (no default image: run on a scratch copy, never on a master image):
#   SPK_VM       Cuis VM executable
#   SPK_IMAGE    image to run (a scratch copy)
#   SPK_RSR_PKG  directory with RSR-Base/RSR-Cuis/RSR-Core.pck.st (RSR-Cuis repository, cuis/pkg/)
#   SPK_ANN_PKG  directory with Announcements.pck.st (default: ../Announcements/pkg next to this repository)
#   SPK_CULL_PKG the .pck.st file of the package that provides BlockClosure>>cull: (any provider; default: none given,
#                the harness then runs Feature require: 'SqueakCompatibility', Cuis's own package, from the image's package path)
#   SPK_PKG      directory with the Sparkle .pck.st files (default: cuis/pkg/ of this repository)
#   SPK_OUT      output directory (default: ${TMPDIR:-${TEMP:-/tmp}}/sparkle-cuis); the run writes run.txt there (+ err.txt)
#   SPK_FFI_PKG  directory with GemStoneFFI.pck.st (default: CuisGemStoneFFI/ next to this repository)
#   SPK_HOST, SPK_PORT  Smalltalk globals #SpkHost / #SpkPort for headless-session.st (default 127.0.0.1 29299)
#   SPK_MODE     direct (default) or gci: which connection profile headless-session.st uses (global #SpkMode)
#   GCI mode (globals #SpkStone #SpkNetldi #SpkUser #SpkLibDir #SpkVersion #SpkPasswordFile):
#   SPK_STONE (default gs64stone), SPK_NETLDI (name or port), SPK_USER (default DataCurator),
#   SPK_LIBDIR (GemStone client libraries: <dir>/<version>/64bit/), SPK_VERSION (default 3.7.6),
#   SPK_PASSWORD_FILE (a file holding the password), or SPK_PASSWORD: then run.sh writes it to a private file
#   in the output directory and deletes it after the run (the password never goes on the VM command line).
set -u
: "${SPK_VM:?set SPK_VM}" "${SPK_IMAGE:?set SPK_IMAGE}" "${SPK_RSR_PKG:?set SPK_RSR_PKG}"
HERE="$(cd "$(dirname "$0")" && pwd)"
m() { cygpath -m "$1" 2>/dev/null || echo "$1"; }
SCRIPT="$(m "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")")"; T="${2:-600}"
OUT="$(m "${SPK_OUT:-${TMPDIR:-${TEMP:-/tmp}}/sparkle-cuis}")"; mkdir -p "$OUT"; rm -f "$OUT/run.txt" "$OUT/err.txt"
PKG="$(m "${SPK_PKG:-$HERE/../pkg}")"; RSR="$(m "$SPK_RSR_PKG")"; ANN="$(m "${SPK_ANN_PKG:-$HERE/../../../Announcements/pkg}")"; CULL=""; [ -n "${SPK_CULL_PKG:-}" ] && CULL="$(m "$SPK_CULL_PKG")"; HARNESS="$(m "$HERE/harness.st")"
HOST="${SPK_HOST:-127.0.0.1}"; PORT="${SPK_PORT:-29299}"; FFI="$(m "${SPK_FFI_PKG:-$HERE/../../../CuisGemStoneFFI/cuis/pkg}")"
MODE="${SPK_MODE:-direct}"; PWFILE="${SPK_PASSWORD_FILE:-}"; PWTMP=""
if [ "$MODE" = gci ] && [ -z "$PWFILE" ] && [ -n "${SPK_PASSWORD:-}" ]; then
  PWTMP="$OUT/.spk-password"; (umask 077; printf '%s' "$SPK_PASSWORD" > "$PWTMP"); PWFILE="$PWTMP"
  trap 'rm -f "$PWTMP"' EXIT
fi
[ -n "$PWFILE" ] && PWFILE="$(m "$PWFILE")"
GCI="Smalltalk at: #SpkMode put: '$MODE'. Smalltalk at: #SpkStone put: '${SPK_STONE:-gs64stone}'. Smalltalk at: #SpkNetldi put: '${SPK_NETLDI:-}'. Smalltalk at: #SpkUser put: '${SPK_USER:-DataCurator}'. Smalltalk at: #SpkLibDir put: '$(m "${SPK_LIBDIR:-.}")'. Smalltalk at: #SpkVersion put: '${SPK_VERSION:-3.7.6}'. Smalltalk at: #SpkPasswordFile put: '$PWFILE'."
cd "$(dirname "$SPK_IMAGE")/.." || exit 2
timeout "$T" "$SPK_VM" -headless "$SPK_IMAGE" -d "Smalltalk at: #SpkOut put: '$OUT'. Smalltalk at: #SpkPkg put: '$PKG'. Smalltalk at: #SpkRsrPkg put: '$RSR'. Smalltalk at: #SpkAnnPkg put: '$ANN'. Smalltalk at: #SpkCullPkg put: '$CULL'. Smalltalk at: #SpkFfiPkg put: '$FFI'. $GCI Smalltalk at: #SpkHost put: '$HOST'. Smalltalk at: #SpkPort put: $PORT. [ [ '$HARNESS' asFileEntry readStreamDo: [ :s | s fileIn ]. '$SCRIPT' asFileEntry readStreamDo: [ :s | s fileIn ] ] on: Error do: [ :e | '$OUT/err.txt' asFileEntry fileContents: e class name , ' ' , e messageText asString ] ] ensure: [ Smalltalk quitPrimitive ]"
echo "exit=$?"; cat "$OUT/run.txt" 2>/dev/null; [ -f "$OUT/err.txt" ] && { echo "--- err:"; cat "$OUT/err.txt"; }
