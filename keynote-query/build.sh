#!/usr/bin/env bash
# Builds the Rust program, and the native Spinoff one when SPINEL_ROOT names a built Spinel checkout.
# RUBIES lists the Rubies to install the gems for, as in ./run.
# SQLITE is where the one SQLite that every program links is installed.
set -euo pipefail
cd "$(dirname "$0")"
SQLITE=${SQLITE:-$(brew --prefix sqlite)}
mkdir -p build
bundle config set --local path vendor/bundle
bundle config set --local build.sqlite3 "--enable-system-libraries --with-sqlite3-dir=$SQLITE"
IFS=, read -ra rubies <<< "${RUBIES:-ruby}"
for ruby in "${rubies[@]}"; do
  ruby=$(command -v "${ruby%% *}")
  PATH="$(dirname "$ruby"):$PATH" "$ruby" -S bundle install --quiet
done
(cd rust && PKG_CONFIG_PATH="$SQLITE/lib/pkgconfig" cargo build --release --quiet)
if [ -n "${SPINEL_ROOT:-}" ]; then
  gem_dir() { bundle exec ruby -e 'print Gem::Specification.find_by_name(ARGV[0]).full_gem_path' "$1"; }
  CPATH="$SQLITE/include" LIBRARY_PATH="$SQLITE/lib" "$SPINEL_ROOT/bin/spinel" --strict-require --no-inline-rbs \
    --rbs "$(gem_dir spin-off)/sig" --strict-rbs -I "$(gem_dir spin-off)/lib" -I "$(gem_dir spin-span)/lib" \
    spinoff.rb -o build/spinoff
fi
