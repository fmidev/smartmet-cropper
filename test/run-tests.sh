#!/bin/bash
#
# Smoke tests for cropper and cropper_auth in command line mode
#
# Usage: run-tests.sh <directory containing the binaries>

bindir=${1:-..}
tmpdir=$(pwd)/tmp
rm -rf "$tmpdir"
mkdir -p "$tmpdir"

# Never run in CGI mode, and keep the cache out of /tmp/cropper
unset QUERY_STRING HTTP_IF_MODIFIED_SINCE

failures=0

ok() { printf '%-50s OK\n' "$1"; }
fail() { printf '%-50s FAIL: %s\n' "$1" "$2"; failures=$((failures + 1)); }

# Print "<width>x<height>" from the PNG IHDR chunk
png_size() {
    local hex
    hex=$(od -An -tx1 -j16 -N8 "$1" | tr -d ' \n')
    [ ${#hex} -eq 16 ] || return 1
    echo "$((16#${hex:0:8}))x$((16#${hex:8:8}))"
}

is_png() { [ "$(od -An -tx1 -N8 "$1" | tr -d ' \n')" = "89504e470d0a1a0a" ]; }

for prog in cropper cropper_auth; do
    exe="$bindir/$prog"
    if [ ! -x "$exe" ]; then
        fail "$prog" "missing executable $exe"
        continue
    fi

    name="$prog -h"
    if "$exe" -h | grep -q "Usage:"; then ok "$name"; else fail "$name" "no usage output"; fi

    name="$prog corner crop to file"
    out="$tmpdir/$prog-corner.png"
    if "$exe" -f data/input.png -g 20x10+5+5 -o "$out" && is_png "$out" &&
        [ "$(png_size "$out")" = "20x10" ]; then
        ok "$name"
    else
        fail "$name" "got $(png_size "$out" 2>/dev/null)"
    fi

    name="$prog center crop to file"
    out="$tmpdir/$prog-center.png"
    if "$exe" -f data/input.png -c 10x12+20+15 -o "$out" && is_png "$out" &&
        [ "$(png_size "$out")" = "10x12" ]; then
        ok "$name"
    else
        fail "$name" "got $(png_size "$out" 2>/dev/null)"
    fi

    name="$prog crop to stdout with headers"
    out="$tmpdir/$prog-stdout.txt"
    if "$exe" -f data/input.png -g 8x6+0+0 -C > "$out" &&
        head -1 "$out" | grep -q "^Status: 200 OK" &&
        grep -aq "^Content-Type: image/png" "$out"; then
        ok "$name"
    else
        fail "$name" "unexpected output"
    fi

    name="$prog missing image"
    if "$exe" -f data/nonexistent.png -g 8x6+0+0 -o "$tmpdir/x.png" 2>/dev/null; then
        fail "$name" "succeeded unexpectedly"
    else
        ok "$name"
    fi
done

if [ $failures -ne 0 ]; then
    echo "$failures test(s) failed"
    exit 1
fi
echo "All tests passed"
