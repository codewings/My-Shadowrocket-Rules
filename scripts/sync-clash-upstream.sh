#!/usr/bin/env bash
# Force-sync the Clash upstream (LingJingMaster/Clash-Rules) into clash/.
# clash/ is a pure mirror of the Clash upstream, regenerated on every sync;
# all personalization happens afterwards via scripts/apply-custom-rules.sh.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

CLASH_REF="${1:-clash-upstream/main}"
DIR="clash"
UPSTREAM_URL="https://github.com/LingJingMaster/Clash-Rules.git"

# Allow standalone local runs without a configured remote
if ! git rev-parse --verify --quiet "$CLASH_REF" >/dev/null 2>&1; then
  echo "Ref $CLASH_REF not found locally; fetching $UPSTREAM_URL"
  git fetch "$UPSTREAM_URL" main
  CLASH_REF=FETCH_HEAD
fi

# 1) Remove mirrored files that no longer exist upstream
while IFS= read -r f; do
  rel="${f#"$DIR"/}"
  if git cat-file -e "$CLASH_REF:$rel" 2>/dev/null; then continue; fi
  git rm -q -f --ignore-unmatch "$f"
done < <(git ls-files "$DIR")

# 2) Copy every upstream file into the mirror
count=0
while IFS= read -r f; do
  mkdir -p "$DIR/$(dirname "$f")"
  git show "$CLASH_REF:$f" > "$DIR/$f"
  count=$((count + 1))
done < <(git ls-tree -r --name-only "$CLASH_REF")
git add "$DIR"

echo "Synced $count files from LingJingMaster/Clash-Rules ($(git rev-parse "$CLASH_REF")) into $DIR/"
