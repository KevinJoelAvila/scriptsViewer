#!/usr/bin/env bash
# Lists executable files in ~/.local/bin and prints one TSV line per script:
#   filename <TAB> scName <TAB> ScDescription
# The QML overlay parses this output. No network, no sudo, no temporary files.

dir="${HOME}/.local/bin"
[[ -d "$dir" ]] || exit 0

shopt -s nullglob

for f in "$dir"/*; do
  [[ -f "$f" ]] || continue
  [[ -x "$f" ]] || continue

  name=$(basename -- "$f")

  scName=$(sed -nE 's/^[[:space:]]*(export[[:space:]]+|readonly[[:space:]]+|declare[[:space:]]+-[a-zA-Z]+[[:space:]]+|const[[:space:]]+|let[[:space:]]+|var[[:space:]]+)?[sS][cC][nN]ame[[:space:]]*=[[:space:]]*(.*)$/\2/p' "$f" | head -n1)
  scDesc=$(sed -nE 's/^[[:space:]]*(export[[:space:]]+|readonly[[:space:]]+|declare[[:space:]]+-[a-zA-Z]+[[:space:]]+|const[[:space:]]+|let[[:space:]]+|var[[:space:]]+)?[sS][cC][dD]escription[[:space:]]*=[[:space:]]*(.*)$/\2/p' "$f" | head -n1)

  # Strip matching single or double quotes around the value.
  scName=${scName#\"}; scName=${scName%\"}; scName=${scName#\'}; scName=${scName%\'}
  scDesc=${scDesc#\"}; scDesc=${scDesc%\"}; scDesc=${scDesc#\'}; scDesc=${scDesc%\'}

  printf '%s\t%s\t%s\n' "$name" "$scName" "$scDesc"
done
