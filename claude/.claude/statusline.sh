#!/bin/bash
# Claude Code status line: model · directory · branch(*) · context %.
# Catppuccin Mocha colours, to match Ghostty and Neovim.
# Claude Code pipes session JSON on stdin; see https://code.claude.com/docs/en/statusline

input=$(cat)

model=$(jq -r '.model.display_name // "?"' <<<"$input")
dir=$(jq -r '.cwd // .workspace.current_dir // empty' <<<"$input")
pct=$(jq -r '.context_window.used_percentage // empty' <<<"$input")

rgb() { printf '\033[38;2;%d;%d;%dm' "$1" "$2" "$3"; }
mauve=$(rgb 203 166 247)
blue=$(rgb 137 180 250)
green=$(rgb 166 227 161)
yellow=$(rgb 249 226 175)
peach=$(rgb 250 179 135)
red=$(rgb 243 139 168)
dim=$(rgb 108 112 134)
reset=$'\033[0m'
sep=" ${dim}·${reset} "

out="${mauve}${model}${reset}"

if [[ -n "$dir" ]]; then
  out+="${sep}${blue}${dir/#$HOME/~}${reset}"

  # --no-optional-locks: never contend with a git command Claude is running.
  if branch=$(git -C "$dir" --no-optional-locks branch --show-current 2>/dev/null) &&
    [[ -n "$branch" ]]; then
    dirty=""
    [[ -n $(git -C "$dir" --no-optional-locks status --porcelain 2>/dev/null | head -1) ]] &&
      dirty="${peach}*"
    out+="${sep}${green}${branch}${dirty}${reset}"
  fi
fi

if [[ -n "$pct" ]]; then
  pct=${pct%.*}
  if ((pct >= 80)); then colour=$red
  elif ((pct >= 50)); then colour=$yellow
  else colour=$green
  fi
  out+="${sep}${colour}${pct}% ctx${reset}"
fi

printf '%s\n' "$out"
