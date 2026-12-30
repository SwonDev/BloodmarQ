#!/bin/sh
# Construye .tools/motor/libbloodmarq-oido.dylib, lo que entiende la voz: TinyASR (Apache 2.0, https://github.com/dkaraush/tinyasr), que está en Rust y no
# depende de nada. Hace falta `cargo`. Se fija la versión y la suma de su código; los modelos los baja la app (apps/bloodmarq/lenguas.blood).
# Uso: empaquetado/oido.sh
set -eu
cd "$(dirname "$0")/.."
V=c2e03f26442ab2e4b9e14c3919a85eede2f86d84
SUMA=15cce7478d9d84f1b9846f253b5c7d17f30d8dc3bf844fd276e1a53634892dd7
FUENTES="Cargo.toml LICENSE include/tinyasr.h include/tinylid.h src/compat.rs src/context.rs src/fbank.rs src/ffi.rs src/file.rs src/kernels.rs src/lib.rs src/lid/ffi.rs src/lid/gemm.rs src/lid/mod.rs src/model.rs src/no_std_runtime.rs src/onnx.rs src/par.rs src/pool.rs src/session.rs src/text.rs src/tinypar.rs src/vad.rs src/zapformer.rs"
M=.tools/motor S=.tools/motor/libbloodmarq-oido.dylib; mkdir -p $M
SELLO="$SUMA $(shasum -a 256 "$0" | cut -c1-64)"
[ -f $S ] && [ "$(cat $M/oido.sello 2>/dev/null)" = "$SELLO" ] && exit 0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
# De uno en uno: el repositorio entero lleva los modelos y pesa más de un giga.
echo "$FUENTES" | tr ' ' '\n' | xargs -P 8 -I{} curl -sfL --retry 5 --create-dirs -o "$T/{}" "https://raw.githubusercontent.com/dkaraush/tinyasr/$V/{}"
[ "$(cd "$T" && shasum -a 256 $FUENTES | shasum -a 256 | cut -c1-64)" = "$SUMA" ] || { echo "El código de TinyASR no es el esperado" >&2; exit 1; }
# Sin la ruta de quien compila dentro.
(cd "$T" && MACOSX_DEPLOYMENT_TARGET=15.0 RUSTFLAGS="--remap-path-prefix=$T=oido --remap-path-prefix=$HOME=casa -C link-arg=-Wl,-install_name,@rpath/libbloodmarq-oido.dylib" cargo rustc --release --quiet --features c-api --crate-type cdylib --target aarch64-apple-darwin)
cp "$T/target/aarch64-apple-darwin/release/libtinyasr.dylib" $S; strip -x $S; codesign --sign - --force $S
! strings $S | grep -qF "$HOME" || { echo "La biblioteca lleva dentro una ruta de quien compila" >&2; rm $S; exit 1; }
cp "$T/LICENSE" $M/oido.LICENSE; echo "$SELLO" > $M/oido.sello
