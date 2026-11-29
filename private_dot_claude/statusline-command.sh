#!/usr/bin/env bash
# Three-line status line for Claude Code.
#
# Line 1: model | effort | folder | git branch + dirty mark + lines changed vs HEAD | session duration | session cost
# Line 2: context tokens | claude.ai org (email) | 5-hour rate limit bar
# Line 3: 7-day rate limit bar
#
# Rate limit lines appear only for claude.ai subscribers (the fields are absent otherwise).
set -uo pipefail

SEP=$'\x1f'
IFS="$SEP" read -r model effort cwd duration_ms cost ctx_used ctx_size ctx_pct \
  five_pct five_reset week_pct week_reset < <(
    jq -r '[
      .model.display_name // "?",
      .effort.level // "",
      .workspace.current_dir // .cwd // "",
      (.cost.total_duration_ms // 0 | floor),
      (.cost.total_cost_usd // 0),
      (.context_window.total_input_tokens // 0),
      (.context_window.context_window_size // 0),
      (.context_window.used_percentage // 0 | floor),
      (.rate_limits.five_hour.used_percentage // ""),
      (.rate_limits.five_hour.resets_at // ""),
      (.rate_limits.seven_day.used_percentage // ""),
      (.rate_limits.seven_day.resets_at // "")
    ] | map(tostring) | join("\u001f")'
  )

emit() { printf '\033[%sm%s\033[0m' "$1" "$2"; }
plain() { printf '%s' "$1"; }

tokens() {
  local n=$1
  if [ "$n" -lt 1000 ]; then
    printf '%d' "$n"
  elif [ "$n" -lt 1000000 ]; then
    printf '%d.%dk' $((n / 1000)) $((n % 1000 / 100))
  else
    printf '%d.%dM' $((n / 1000000)) $((n % 1000000 / 100000))
  fi | sed 's/\.0\([kM]\)/\1/'
}

duration() {
  local s=$(($1 / 1000))
  if [ "$s" -lt 60 ]; then
    printf '%ds' "$s"
  elif [ "$s" -lt 3600 ]; then
    printf '%dm %ds' $((s / 60)) $((s % 60))
  else
    printf '%dh %dm' $((s / 3600)) $((s % 3600 / 60))
  fi
}

until_reset() {
  local d=$(($1 - $(date +%s)))
  if [ "$d" -le 0 ]; then
    return
  elif [ "$d" -lt 3600 ]; then
    printf 'T-%dm' $((d / 60))
  elif [ "$d" -lt 86400 ]; then
    printf 'T-%dh%02dm' $((d / 3600)) $((d % 3600 / 60))
  else
    printf 'T-%dd%02dh' $((d / 86400)) $((d % 86400 / 3600))
  fi
}

bar() {
  local p=${1%.*} out="" i
  [ "$p" -gt 100 ] && p=100
  local n=$(((p * 10 + 50) / 100))
  for ((i = 0; i < 10; i++)); do
    if [ "$i" -lt "$n" ]; then out+='▰'; else out+='▱'; fi
  done
  printf '%s' "$out"
}

limit_segment() {
  local style=$1 pct=$2 reset=$3
  emit "$style" "$(bar "$pct")"
  plain ' ~ '
  emit "$style" "${pct}% $(until_reset "${reset%.*}")"
}

# Line 1
emit '1;38;2;30;213;107' "🤖 $model"
if [ -n "$effort" ]; then
  plain ' | '
  emit '1;38;2;205;214;244' "Effort $effort"
fi
plain ' | '
emit '1;38;2;137;180;250' "📂 ${cwd##*/}"
branch=""
[ -n "$cwd" ] && branch=$(git -C "$cwd" branch --show-current 2>/dev/null)
if [ -n "$branch" ]; then
  plain ' | '
  emit '3;38;2;166;227;161' "🌳 $branch "
  if [ -n "$(git -C "$cwd" status --porcelain 2>/dev/null | head -1)" ]; then
    emit '38;2;220;91;91' '✗'
  else
    emit '38;2;94;255;0' '✓'
  fi
  read -r added removed < <(git -C "$cwd" diff HEAD --numstat 2>/dev/null |
    awk '{a += $1; r += $2} END {print a + 0, r + 0}')
  if [ "${added:-0}" -gt 0 ] || [ "${removed:-0}" -gt 0 ]; then
    plain ' '
    emit '38;2;94;255;0' "+$added"
    plain ' '
    emit '38;2;220;91;91' "-$removed"
  fi
fi
plain ' | '
emit '38;2;220;91;91' "⌛ $(duration "$duration_ms")"
plain ' | '
emit '38;2;249;226;175' "💰 \$$(LC_NUMERIC=C printf '%.2f' "$cost")"
printf '\n'

# Line 2
if [ "$ctx_pct" -ge 75 ]; then
  ctx_style='1;38;5;167'
elif [ "$ctx_pct" -ge 40 ]; then
  ctx_style='1;38;5;214'
elif [ "$ctx_pct" -ge 25 ]; then
  ctx_style='1;38;5;226'
else
  ctx_style='1;38;5;114'
fi
emit '1;38;2;205;214;244' '🚀 Context '
emit "$ctx_style" "$(tokens "$ctx_used")/$(tokens "$ctx_size") (${ctx_pct}%)"
account=$(jq -r '.oauthAccount // empty | "\(.organizationName) (\(.emailAddress))"' \
  ~/.claude.json 2>/dev/null)
if [ -n "$account" ]; then
  plain ' | '
  emit '38;2;250;179;135' "🏢 $account"
fi
if [ -n "$five_pct" ]; then
  plain ' | '
  emit '38;2;47;223;66' '🔥 Session 5h '
  limit_segment '38;2;52;226;226' "$five_pct" "$five_reset"
fi

# Line 3
if [ -n "$week_pct" ]; then
  printf '\n'
  plain '🌙 Weekly     '
  limit_segment '96' "$week_pct" "$week_reset"
fi
