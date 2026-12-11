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
# Flat rules file:
#   Rules-flat.list is regenerated from the upstream [Rule] decisions with the
#   custom rules on top. All group policies are reduced to PROXY / REJECT /
#   DIRECT: domestic/private/apple/bank groups -> DIRECT, leak-protection
#   groups -> REJECT, everything else (incl. FINAL) -> PROXY. Every RULE-SET /
#   DOMAIN-SET reference is expanded in place, making the file self-contained
#   (needs network for third-party sources; failed fetches keep the reference).
#
# The script is idempotent: running it twice will not duplicate rules.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

UPSTREAM_REPO="LingJingMaster/Shadowrocket-Rules"
FORK_REPO="codewings/My-Shadowrocket-Rules"

CONF="Shadowrocket.conf"
FLAT_OUT="Rules-flat.list"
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

# --- 3) Flat rules file (no groups: PROXY / REJECT / DIRECT only) ------------
# Generated from the upstream [Rule] decisions with the custom rules on top.
# Every RULE-SET / DOMAIN-SET reference is expanded in place, so the file is
# fully self-contained. Fork URLs resolve to local repo files; third-party
# URLs (blackmatrix7) are downloaded (cached per run). If a download fails,
# the reference line is kept unchanged with a warning — never a broken file.
FETCH_CACHE="$(mktemp -d)"
trap 'rm -rf "$FETCH_CACHE"' EXIT

map_policy() { # reduce an upstream policy to PROXY / REJECT / DIRECT
  case "$1" in
    DIRECT|REJECT|PROXY) printf '%s' "$1" ;;
    "🔒 国内服务"|"🏠 私有网络"|"🍏 苹果服务"|"🏦 汇丰香港"|"🏦 香港银行") printf 'DIRECT' ;;
    "🧱 DNS 防泄露"|"🛡️ WebRTC 防泄露") printf 'REJECT' ;;
    *) printf 'PROXY' ;; # every regional/selection/service group routes via proxy
  esac
}

fetch_source() { # $1=url -> echo usable local path; fail if unavailable
  local f key
  case "$1" in
    "https://raw.githubusercontent.com/${FORK_REPO}/"*)
      f="${1##*/}" # fork rule-set URLs always reference repo-root files
      if [ -f "$f" ]; then
        printf '%s' "$f"
        return 0
      fi
      return 1
      ;;
  esac
  key="$(printf '%s' "$1" | cksum | cut -d' ' -f1)"
  f="$FETCH_CACHE/$key"
  if [ ! -f "$f" ]; then
    if ! curl -fsSL --retry 4 --retry-delay 2 --connect-timeout 20 --max-time 300 "$1" -o "$f.part"; then
      rm -f "$f.part"
      echo "  flat: WARNING: could not fetch $1" >&2
      return 1
    fi
    mv "$f.part" "$f"
  fi
  printf '%s' "$f"
}

expand_ruleset() { # $1=local source file  $2=policy  $3=kind(ruleset|domainset)
  echo "# ---- expanded from ${3} source, policy ${2} ----"
  if [ "$3" = "domainset" ]; then
    # bare domains one per line -> DOMAIN-SUFFIX entries
    sed -e '/^[[:space:]]*#/d' -e '/^[[:space:]]*$/d' \
      -e 's/^+\.//' -e 's/^\*\.//' "$1" \
      | awk -v p="$2" '{ printf "DOMAIN-SUFFIX,%s,%s\n", $0, p }'
  else
    # TYPE,value[,options...] -> insert the policy right after the value
    awk -v p="$2" '
      /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
      {
        n = split($0, f, ",")
        if (n < 2) { print; next }
        out = f[1] "," f[2] "," p
        for (i = 3; i <= n; i++) out = out "," f[i]
        print out
      }
    ' "$1"
  fi
}

emit_rule() { # print one rule line with its policy mapped (comments pass through)
  local line="$1"
  case "$line" in
    ''|'#'*) printf '%s\n' "$line"; return ;;
  esac
  if [ "${line#AND,}" != "$line" ]; then
    # logic rules keep everything before the LAST comma as the condition
    local pol="${line##*,}"
    printf '%s,%s\n' "${line%,*}" "$(map_policy "$pol")"
    return
  fi
  local oldIFS="$IFS"
  IFS=','
  # shellcheck disable=SC2206
  local parts=($line)
  IFS="$oldIFS"
  if [ "${#parts[@]}" -eq 2 ] && [ "${parts[0]}" = "FINAL" ]; then
    printf 'FINAL,%s\n' "$(map_policy "${parts[1]}")"
    return
  fi
  if [ "${#parts[@]}" -lt 3 ] || [ -z "${parts[2]}" ]; then
    printf '%s\n' "$line" # malformed / policy-less line: keep untouched
    return
  fi
  parts[2]="$(map_policy "${parts[2]}")"
  case "${parts[0]}" in
    RULE-SET|DOMAIN-SET)
      local kind="ruleset" src
      if [ "${parts[0]}" = "DOMAIN-SET" ]; then kind="domainset"; fi
      if src="$(fetch_source "${parts[1]}")"; then
        expand_ruleset "$src" "${parts[2]}" "$kind"
      else
        echo "# WARNING: could not expand ${parts[1]}; kept as reference"
        printf '%s,%s,%s\n' "${parts[0]}" "${parts[1]}" "${parts[2]}"
      fi
      ;;
    *)
      local joined
      joined="$(IFS=,; printf '%s' "${parts[*]}")"
      printf '%s\n' "$joined"
      ;;
  esac
}

if [ -f "$CONF" ]; then
  {
    echo "# Flat rules — generated by scripts/apply-custom-rules.sh, do not edit."
    echo "# Upstream [Rule] decisions + custom rules, group policies reduced to"
    echo "# PROXY / REJECT / DIRECT; all rule-set references fully expanded"
    echo "# (self-contained). Sources are noted in comments per block."
    echo ""
    if [ -f "$RULES_OVERLAY" ] && has_content "$RULES_OVERLAY"; then
      echo "$BEGIN_MARKER"
      while IFS= read -r line || [ -n "$line" ]; do
        emit_rule "$line"
      done < "$RULES_OVERLAY"
      echo "$END_MARKER"
      echo ""
    fi
    # upstream [Rule] section (custom marker block already excluded)
    awk -v begin="$BEGIN_MARKER" -v end="$END_MARKER" '
      /^\[Rule\]/ { in_rule = 1; next }
      /^\[/        { in_rule = 0; next }
      in_rule {
        if ($0 == begin) { skip = 1; next }
        if ($0 == end)   { skip = 0; next }
        if (!skip) print
      }
    ' "$CONF" | while IFS= read -r line || [ -n "$line" ]; do
      emit_rule "$line"
    done
  } > "$FLAT_OUT"
fi

echo "Custom rules applied."
