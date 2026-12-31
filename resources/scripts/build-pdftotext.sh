#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT=resources/Servers
mkdir -p "$OUT"
HASH=$(shasum -a 256 resources/scripts/build-pdftotext.sh resources/pdftotext/{compile.sh,data.patch} | shasum -a 256)
SOURCE="Detours-$(cat VERSION)-pdftotext-source.tar.gz"
if [[ -s "$OUT/.pdf-hash" && $(cat "$OUT/.pdf-hash") == "$HASH" ]]; then
    READY=yes
    for FILE in pdftotext pdftotext.exe poppler-data.zip pdf-licenses.txt pdftotext-source.tar.gz; do
        [[ -s "$OUT/$FILE" ]] || READY=no
    done
    if [[ $READY == yes ]]; then
        if [[ ! -s "$OUT/$SOURCE" ]] || ! cmp -s "$OUT/pdftotext-source.tar.gz" "$OUT/$SOURCE"; then
            cp "$OUT/pdftotext-source.tar.gz" "$OUT/$SOURCE"
        fi
        exit 0
    fi
fi
COPYFILE_DISABLE=1 tar --no-xattrs -cf - resources/scripts/build-pdftotext.sh resources/pdftotext/{compile.sh,data.patch} |
    ssh devtest 'docker run --rm -i -w /work alpine:3.22 sh -c "tar xf - && sh resources/pdftotext/compile.sh"' |
    tar -xf - -C "$OUT" pdftotext pdftotext.exe poppler-data.zip pdf-licenses.txt pdftotext-source.tar.gz
cp "$OUT/pdftotext-source.tar.gz" "$OUT/$SOURCE"
printf '%s\n' "$HASH" > "$OUT/.pdf-hash"
echo "RESULT PDF readers ready"
