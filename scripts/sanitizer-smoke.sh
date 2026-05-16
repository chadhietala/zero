#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

out=".zero/sanitizer/zero"
mkdir -p "$(dirname "$out")"

# Apple's libsystem on recent macOS deadlocks AddressSanitizer's init through
# dyld_shared_cache_iterate_text_swift. Use UndefinedBehaviorSanitizer only on
# Darwin; combine with AddressSanitizer on other hosts (e.g. Linux CI).
sanitize_flags="-fsanitize=address,undefined"
if [[ "$(uname)" == "Darwin" ]]; then
  sanitize_flags="-fsanitize=undefined"
fi

cc -std=c11 -Wall -Wextra -Wpedantic -g -O1 $sanitize_flags -I native/zero-c/include native/zero-c/src/*.c -o "$out"

"$out" --version >/dev/null
"$out" check examples/hello.0 >/dev/null
"$out" build --json --target linux-musl-x64 examples/hello.0 --out .zero/sanitizer/hello-linux >/dev/null
"$out" build --json --emit wasm --target wasm32-web examples/direct-wasm-add.0 --out .zero/sanitizer/direct-wasm-add >/dev/null
"$out" graph --json examples/memory-package >/dev/null
"$out" size --json examples/memory-package >/dev/null
"$out" mem --json examples/hello.0 >/dev/null
