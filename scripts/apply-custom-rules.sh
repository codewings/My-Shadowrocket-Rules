#!/usr/bin/env bash
# Apply the custom rules stored in custom/ on top of the upstream rule files.
#
# Shadowrocket side:
#   custom/<Name>.list                -> appended to <Name>.list in the repo root
#                                        (the target file is created if missing)
#   custom/Shadowrocket.conf.rules    -> inserted at the TOP of the [Rule] section
#                                        of Shadowrocket.conf (highest priority)
#   URL rewrite                       -> rule-set / update URLs point at this fork
#
# Clash (Mihomo) side (if the clash/ mirror exists):
#   custom/Shadowrocket.conf.rules    -> portable rules are inserted at the TOP
#                                        of clash/Clash.yaml's rules: section;
#                                        unsupported rule types and unknown
#                                        policies are skipped with a warning
#   custom/clash-subscription-url.txt -> first non-comment line replaces the
#                                        proxy-provider placeholder URL
#   URL rewrite                       -> LingJingMaster rule-provider URLs point
#                                        at this fork (root .list files and the
#                                        clash/ mirror)
#
# The script is idempotent: running it twice will not duplicate rules.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

UPSTREAM_REPO="LingJingMaster/Shadowrocket-Rules"
CLASH_UPSTREAM_REPO="LingJingMaster/Clash-Rules"
FORK_REPO="codewings/My-Shadowrocket-Rules"

CONF="Shadowrocket.conf"
CLASH_CONF="clash/Clash.yaml"
CLASH_SUB_FILE="custom/clash-subscription-url.txt"
RULES_OVERLAY="custom/Shadowrocket.conf.rules"
BEGIN_MARKER="# ===== BEGIN custom rules (managed by scripts/apply-custom-rules.sh, do not edit) ====="
END_MARKER="# ===== END custom rules ====="
CLASH_BEGIN="  # ===== BEGIN custom rules (managed by scripts/apply-custom-rules.sh, do not edit) ====="
CLASH_END="  # ===== END custom rules ====="

has_content() { # at least one non-empty, non-comment line
  grep -qvE '^[[:space:]]*(#|$)' "$1"
}

strip_block() { # $1=file  $2=begin marker  $3=end marker
  awk -v begin="$2" -v end="$3" '
    function flush() { if (have_pending) print pending; have_pending = 0 }
    {
      if (skip) {
        if ($0 == end) { skip = 0; skip_next_blank = 1 }
        next
      }
      if ($0 == begin) {
        if (have_pending && pending ~ /^[[:space:]]*$/) have_pending = 0 # drop blank line before the block
        flush()
        skip = 1
        next
      }
      if (skip_next_blank) {
        skip_next_blank = 0
        if ($0 ~ /^[[:space:]]*$/) next # drop blank line after the block
      }
      flush()
      pending = $0
      have_pending = 1
    }
    END { flush() }
  ' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}

# --- 1) .list overlays ------------------------------------------------------
shopt -s nullglob
for overlay in custom/*.list; do
  target="$(basename "$overlay")"
  if [ -f "$target" ]; then
    strip_block "$target" "$BEGIN_MARKER" "$END_MARKER"
  fi
  if ! has_content "$overlay"; then
    continue # nothing effective to add
  fi
  {
    echo ""
    echo "$BEGIN_MARKER"
    cat "$overlay"
    echo "$END_MARKER"
  } >> "$target"
done

# --- 2) [Rule] overlay for Shadowrocket.conf --------------------------------
if [ -f "$CONF" ]; then
  strip_block "$CONF" "$BEGIN_MARKER" "$END_MARKER"
  if [ -f "$RULES_OVERLAY" ] && has_content "$RULES_OVERLAY"; then
    awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" -v overlay="$RULES_OVERLAY" '
      BEGIN {
        while ((getline line < overlay) > 0)
          block = block line "\n"
      }
      /^\[Rule\][[:space:]]*$/ && !done {
        print
        print ""
        print begin
        printf "%s", block
        print end
        print ""
        done = 1
        next
      }
      { print }
    ' "$CONF" > "$CONF.tmp" && mv "$CONF.tmp" "$CONF"
    if ! grep -qF "$BEGIN_MARKER" "$CONF"; then
      echo "WARNING: no [Rule] section found in $CONF; custom rules were NOT inserted." >&2
    fi
  fi

  # Point rule-set / update URLs at this fork
  sed -i.bak \
    "s|https://raw\.githubusercontent\.com/${UPSTREAM_REPO}/|https://raw.githubusercontent.com/${FORK_REPO}/|g" \
    "$CONF" && rm -f "$CONF.bak"
fi

# --- 3) Clash (Mihomo) overlay ----------------------------------------------
is_clash_policy() { # valid built-in or a proxy-group defined in the clash config
  case "$1" in
    DIRECT|REJECT|REJECT-DROP|PASS) return 0 ;;
  esac
  if sed -n '/^proxy-groups:/,/^[a-z][a-z-]*:$/p' "$CLASH_CONF" | grep -qF "'$1'"; then
    return 0
  fi
  return 1
}

if [ -f "$CLASH_CONF" ]; then
  strip_block "$CLASH_CONF" "$CLASH_BEGIN" "$CLASH_END"

  if [ -f "$RULES_OVERLAY" ] && has_content "$RULES_OVERLAY"; then
    portable_file="$(mktemp)"
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in
        ''|'#'*) continue ;;
      esac
      rtype="${line%%,*}"
      case "$rtype" in
        DOMAIN|DOMAIN-SUFFIX|DOMAIN-KEYWORD|IP-CIDR|IP-CIDR6|GEOIP|IP-ASN) ;;
        *)
          echo "  clash: skip unsupported rule type: $line" >&2
          continue
          ;;
      esac
      policy="$(printf '%s' "$line" | cut -d, -f3)"
      if ! is_clash_policy "$policy"; then
        echo "  clash: skip unknown policy '$policy': $line" >&2
        continue
      fi
      printf '  - %s\n' "$line" >> "$portable_file"
    done < "$RULES_OVERLAY"

    if [ -s "$portable_file" ]; then
      awk -v begin="$CLASH_BEGIN" -v end="$CLASH_END" -v overlay="$portable_file" '
        BEGIN {
          while ((getline line < overlay) > 0)
            block = block line "\n"
        }
        /^rules:[[:space:]]*$/ && !done {
          print
          print begin
          printf "%s", block
          print end
          done = 1
          next
        }
        { print }
      ' "$CLASH_CONF" > "$CLASH_CONF.tmp" && mv "$CLASH_CONF.tmp" "$CLASH_CONF"
      if ! grep -qF "$CLASH_BEGIN" "$CLASH_CONF"; then
        echo "WARNING: no rules: section found in $CLASH_CONF; custom rules were NOT inserted." >&2
      fi
    fi
    rm -f "$portable_file"
  fi

  # Personal proxy subscription replaces the upstream placeholder
  if [ -f "$CLASH_SUB_FILE" ]; then
    sub_url="$(grep -vE '^[[:space:]]*(#|$)' "$CLASH_SUB_FILE" | head -n 1)"
    if [ -n "$sub_url" ]; then
      sed -i.bak \
        "s|https://example\.com/replace-with-your-subscription-url|${sub_url}|g" \
        "$CLASH_CONF" && rm -f "$CLASH_CONF.bak"
    fi
  fi

  # Point rule-provider URLs at this fork:
  #   .list files (from the Shadowrocket upstream) -> repo root of this fork
  #   rules/*.yaml (from the Clash upstream)        -> the clash/ mirror
  sed -i.bak \
    -e "s|https://raw\.githubusercontent\.com/${UPSTREAM_REPO}/|https://raw.githubusercontent.com/${FORK_REPO}/|g" \
    -e "s|https://raw\.githubusercontent\.com/${CLASH_UPSTREAM_REPO}/refs/heads/main/|https://raw.githubusercontent.com/${FORK_REPO}/refs/heads/main/clash/|g" \
    -e "s|https://raw\.githubusercontent\.com/${CLASH_UPSTREAM_REPO}/main/|https://raw.githubusercontent.com/${FORK_REPO}/main/clash/|g" \
    "$CLASH_CONF" && rm -f "$CLASH_CONF.bak"
fi

echo "Custom rules applied."
