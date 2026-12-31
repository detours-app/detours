#!/bin/sh
set -eu
exec 3>&1 1>&2
apk add --no-cache build-base cmake ninja pkgconf python3 xz curl patch zip mingw-w64-gcc
fetch() {
    curl --fail --silent --show-error --location --retry 2 -o "$1" "$2"
    echo "$3  $1" | sha256sum -c -
    tar xf "$1"
}
fetch poppler-26.12.0.tar.xz https://poppler.freedesktop.org/poppler-26.12.0.tar.xz 1c15f3b4ce790e30bc3c4d32d98efb068a4d48701820ea377d257ced083be024
fetch freetype-2.13.3.tar.xz https://download.savannah.gnu.org/releases/freetype/freetype-2.13.3.tar.xz 0550350666d427c74daeb85d5ac7bb353acba5f76956395995311a9c6f063289
fetch zlib-1.3.1.tar.gz https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.gz 9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23
fetch brotli-1.1.0.tar.gz https://github.com/google/brotli/archive/refs/tags/v1.1.0.tar.gz e720a6ca29428b803f4ad165371771f5398faba397edf6778837a18599ea13ff
fetch poppler-data-0.4.12.tar.gz https://poppler.freedesktop.org/poppler-data-0.4.12.tar.gz c835b640a40ce357e1b83666aabd95edffa24ddddd49b8daff63adb851cdab74
patch -d poppler-26.12.0 -p1 < resources/pdftotext/data.patch
(cd poppler-data-0.4.12 && zip -qr ../poppler-data.zip cMap cidToUnicode nameToUnicode unicodeMap)
cat poppler-26.12.0/COPYING poppler-data-0.4.12/COPYING* freetype-2.13.3/docs/FTL.TXT zlib-1.3.1/LICENSE brotli-1.1.0/LICENSE >pdf-licenses.txt
SOURCE=pdftotext-source.tar.gz
tar czf "$SOURCE" resources ./*.tar.xz ./*.tar.gz
OPTS="-DENABLE_UTILS=ON -DENABLE_CPP=OFF -DENABLE_GLIB=OFF
 -DENABLE_QT5=OFF -DENABLE_QT6=OFF -DENABLE_BOOST=OFF -DENABLE_NSS3=OFF -DENABLE_GPGME=OFF -DENABLE_LIBCURL=OFF
 -DENABLE_LIBTIFF=OFF -DENABLE_LCMS=OFF -DENABLE_LIBJPEG=OFF -DENABLE_LIBOPENJPEG=OFF -DENABLE_HARFBUZZ=OFF -DBUILD_GTK_TESTS=OFF
 -DBUILD_QT5_TESTS=OFF -DBUILD_QT6_TESTS=OFF -DBUILD_CPP_TESTS=OFF -DBUILD_MANUAL_TESTS=OFF -DRUN_GPERF_IF_PRESENT=OFF
 -DCMAKE_DISABLE_FIND_PACKAGE_Cairo=ON -DCMAKE_DISABLE_FIND_PACKAGE_JPEG=ON"
for TARGET in linux windows; do
    PREFIX=/work/$TARGET
    FONT=generic
    STRIP="strip"
    SUFFIX=
    LIBS="-L$PREFIX/lib -lbrotlidec -lbrotlicommon -lz"
    set -- -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF "-DCMAKE_INSTALL_PREFIX=$PREFIX" "-DCMAKE_PREFIX_PATH=$PREFIX"
    if [ "$TARGET" = windows ]; then
        H=x86_64-w64-mingw32
        FONT=win32
        STRIP=$H-strip
        SUFFIX=.exe
        LIBS="$LIBS -lgdi32 -luser32 -lkernel32"
        set -- "$@" -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_C_COMPILER=$H-gcc -DCMAKE_CXX_COMPILER=$H-g++ -DCMAKE_RC_COMPILER=$H-windres \
            "-DCMAKE_FIND_ROOT_PATH=$PREFIX" -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY
        mkdir -p "$PREFIX"
        tar xf zlib-1.3.1.tar.gz -C "$PREFIX" --strip-components=1
        make -C "$PREFIX" -f win32/Makefile.gcc PREFIX=$H- BINARY_PATH="$PREFIX/bin" INCLUDE_PATH="$PREFIX/include" LIBRARY_PATH="$PREFIX/lib" libz.a install
    else
        (cd zlib-1.3.1 && ./configure --static --prefix="$PREFIX" && make install)
    fi
    export PKG_CONFIG_LIBDIR="$PREFIX/lib/pkgconfig"
    cmake -S freetype-2.13.3 -B "ft-$TARGET" "$@" -DFT_DISABLE_ZLIB=ON -DFT_DISABLE_BZIP2=ON -DFT_DISABLE_PNG=ON -DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_BROTLI=ON
    ninja -C "ft-$TARGET" install
    cmake -S brotli-1.1.0 -B "br-$TARGET" "$@" -DBROTLI_DISABLE_TESTS=ON
    ninja -C "br-$TARGET" install
    # shellcheck disable=SC2086
    cmake -S poppler-26.12.0 -B "pdf-$TARGET" "$@" $OPTS -DFONT_CONFIGURATION="$FONT" -DCMAKE_EXE_LINKER_FLAGS=-static "-DCMAKE_CXX_STANDARD_LIBRARIES=$LIBS"
    ninja -C "pdf-$TARGET" pdftotext
    "$STRIP" -o "pdftotext$SUFFIX" "pdf-$TARGET/utils/pdftotext$SUFFIX"
done
tar cf - pdftotext pdftotext.exe poppler-data.zip pdf-licenses.txt "$SOURCE" >&3
