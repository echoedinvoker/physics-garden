#!/bin/bash
# Sync physics-kb notes to Quartz content directory
# Usage: bash sync-notes.sh

set -e

PHYSICS_KB="$HOME/Documents/physics-kb"
GARDEN="$HOME/Documents/physics-garden"
CONTENT="$GARDEN/content"

echo "Syncing physics-kb notes to Quartz..."

# Clean content directory
rm -rf "$CONTENT"/*

# Copy MOC as index page
cp "$PHYSICS_KB/notes/moc/Ch1 物理學與人類生活 MOC.md" "$CONTENT/index.md"

# Copy all note subdirectories (preserve structure for folder navigation)
for dir in concepts scientists formulas applications questions moc; do
  if [ -d "$PHYSICS_KB/notes/$dir" ]; then
    mkdir -p "$CONTENT/$dir"
    cp "$PHYSICS_KB/notes/$dir"/*.md "$CONTENT/$dir/" 2>/dev/null || true
  fi
done

TOTAL=$(find "$CONTENT" -name '*.md' | wc -l)
echo "Synced $TOTAL notes"

# --- Strip broken wikilinks ---
echo "Stripping broken wikilinks..."

# Build list of valid link targets (filenames without .md across all dirs)
VALID_TARGETS=()
while IFS= read -r f; do
  name="$(basename "$f" .md)"
  VALID_TARGETS+=("$name")
done < <(find "$CONTENT" -name '*.md')

while IFS= read -r f; do
  perl -pi -e '
    my @valid = split /\n/, q{'"$(printf '%s\n' "${VALID_TARGETS[@]}")"'};
    my %ok = map { $_ => 1 } @valid;
    s/\[\[([^\]|]+)\|([^\]]+)\]\]/exists $ok{$1} ? "[[$1|$2]]" : "$2"/ge;
    s/(?<!!)\[\[([^\]|]+)\]\]/exists $ok{$1} ? "[[$1]]" : "$1"/ge;
  ' "$f"
done < <(find "$CONTENT" -name '*.md')
echo "Wikilink cleanup done."

# --- Build and deploy ---
echo ""
echo "Building Quartz..."
cd "$GARDEN"
npx quartz build

echo ""
echo "Deploying to Cloudflare Pages..."
wrangler pages deploy public --project-name physics-garden --commit-dirty=true
