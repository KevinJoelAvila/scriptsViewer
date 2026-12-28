#!/usr/bin/env bash
# Lista los scripts ejecutables de ~/.local/bin y emite una línea TSV por script:
#   filename<TAB>scName<TAB>ScDescription
# El overlay QML parsea esta salida. Sin red, sin sudo, sin archivos temporales.

dir="${HOME}/.local/bin"
[[ -d "$dir" ]] || exit 0

shopt -s nullglob

for f in "$dir"/*; do
  [[ -f "$f" ]] || continue
  [[ -x "$f" ]] || continue
  [[ -L "$f" ]] && continue

  name=$(basename -- "$f")

  scName=$(sed -nE 's/^[[:space:]]*(export[[:space:]]+|readonly[[:space:]]+|declare[[:space:]]+-[a-zA-Z]+[[:space:]]+|const[[:space:]]+|let[[:space:]]+|var[[:space:]]+)?[sS][c>
  scDesc=$(sed -nE 's/^[[:space:]]*(export[[:space:]]+|readonly[[:space:]]+|declare[[:space:]]+-[a-zA-Z]+[[:space:]]+|const[[:space:]]+|let[[:space:]]+|var[[:space:]]+)?[sS][c>

  scName=${scName#\"}; scName=${scName%\"}; scName=${scName#\'}; scName=${scName%\'}
  scDesc=${scDesc#\"}; scDesc=${scDesc%\"}; scDesc=${scDesc#\'}; scDesc=${scDesc%\'}

  printf '%s\t%s\t%s\n' "$name" "$scName" "$scDesc"
done
