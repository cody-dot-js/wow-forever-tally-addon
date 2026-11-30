#!/bin/sh
# Builds the release zip: dist/Tally-<version>.zip, with one top folder
# `Tally` that holds only the files the game needs. Tests, tools, and docs
# stay out (see .gitattributes). The zip comes from the last commit, not from
# the working tree.
#
# Usage: tools/package.sh
set -eu

cd "$(dirname "$0")/.."
version=$(sed -n 's/^## Version: *//p' Tally.toc | tr -d '\r')
[ -n "$version" ] || { echo "No '## Version:' line in Tally.toc" >&2; exit 1; }

zip="dist/Tally-$version.zip"
mkdir -p dist
rm -f "$zip"
git archive --format=zip --prefix=Tally/ -o "$zip" HEAD

# Validate the zip: the exact file list, and each file the .toc loads.
expected="Tally/
Tally/Core.lua
Tally/LICENSE
Tally/README.md
Tally/Tally.lua
Tally/Tally.toc"
actual=$(unzip -Z1 "$zip" | LC_ALL=C sort)
if [ "$actual" != "$(printf '%s\n' "$expected" | LC_ALL=C sort)" ]; then
  echo "Unexpected files in $zip:" >&2
  echo "$actual" >&2
  exit 1
fi
for file in $(grep -v '^##' Tally.toc | tr -d '\r' | grep -v '^$'); do
  echo "$actual" | grep -qx "Tally/$file" || { echo "$file is in Tally.toc but not in $zip" >&2; exit 1; }
done

echo "$zip ($(wc -c < "$zip" | tr -d ' ') bytes)"
