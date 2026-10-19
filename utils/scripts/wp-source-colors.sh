#!/usr/bin/env bash
# wp-source-colors.sh — extract matugen source-color candidates (index 0-3)
# Runs all 4 matugen calls in parallel for speed (~4x faster than sequential).
#
# Usage: wp-source-colors.sh <image-path> <output-json-file>
# Writes a JSON object with "sources" (4 hex strings) and "palettes" (4 theme objects).
# Writes "[]" and exits 1 on failure.

readonly INDICES=(0 1 2 3)

fetch_one() {
    local idx="$1" image="$2" tmpdir="$3"
    local json
    json=$(matugen image "$image" \
            --mode dark \
            --source-color-index "$idx" \
            --dry-run \
            --json hex 2>/dev/null)
    [[ -z "$json" ]] && return 1
    echo "$json" | python3 -c "
import sys, json
raw = sys.stdin.read()
if not raw.strip(): sys.exit(1)
d, _ = json.JSONDecoder().raw_decode(raw)
c = d['colors']
dk = 'dark'
result = {
    'source':     c['source_color'][dk]['color'].lower(),
    'bg':         c['background'][dk]['color'].lower(),
    'surface':    c['surface'][dk]['color'].lower(),
    'accent':     c['primary'][dk]['color'].lower(),
    'accentBlue': c['secondary'][dk]['color'].lower(),
    'accentRed':  c['error'][dk]['color'].lower(),
    'fgMain':     c['on_background'][dk]['color'].lower(),
    'fgOnAccent': c['on_primary'][dk]['color'].lower(),
}
print(json.dumps(result))
" 2>/dev/null > "$tmpdir/$idx"
}

image="$1"
outfile="$2"

if [[ -z "$image" || ! -f "$image" || -z "$outfile" ]]; then
    echo "[]" > "$outfile"
    exit 1
fi

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

for i in "${INDICES[@]}"; do
    fetch_one "$i" "$image" "$tmpdir" &
done
wait

sources=()
palettes=()
for i in "${INDICES[@]}"; do
    if [[ -f "$tmpdir/$i" && -s "$tmpdir/$i" ]]; then
        content=$(cat "$tmpdir/$i")
        source=$(echo "$content" | python3 -c "import sys,json; print(json.load(sys.stdin)['source'])")
        sources+=("\"$source\"")
        palettes+=("$content")
    else
        echo "[]" > "$outfile"
        exit 1
    fi
done

python3 -c "
import json, sys
sources = [$(IFS=,; echo "${sources[*]}")]
palettes_raw = [$(for p in "${palettes[@]}"; do echo -n "'$p',"; done)]
palettes = [json.loads(p) for p in palettes_raw]
print(json.dumps({'sources': sources, 'palettes': palettes}))
" > "$outfile"
