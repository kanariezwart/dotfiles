#!/bin/zsh

# Flush Directory Service cache
alias flush="dscacheutil -flushcache && killall -HUP mDNSResponder"

# Clean up LaunchServices to remove duplicates in the "Open With" menu
alias lscleanup="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -kill -r -domain local -domain system -domain user && killall Finder"

# Recursively delete `.DS_Store` files
alias cleanup="find . -type f -name '*.DS_Store' -ls -delete"

# Show/hide hidden files in Finder
alias show="defaults write com.apple.finder AppleShowAllFiles -bool true && killall Finder"
alias hide="defaults write com.apple.finder AppleShowAllFiles -bool false && killall Finder"

# IP addresses
alias localip="ipconfig getifaddr en0"
alias ips="ifconfig -a | grep -o 'inet6\? \(addr:\)\?\s\?\(\(\([0-9]\+\.\)\{3\}[0-9]\+\)\|[a-fA-F0-9:]\+\)' | awk '{ sub(/inet6? (addr:)? ?/, \"\"); print }'"

# Hide/show all desktop icons (useful when presenting)
alias hidedesktop="defaults write com.apple.finder CreateDesktop -bool false && killall Finder"
alias showdesktop="defaults write com.apple.finder CreateDesktop -bool true && killall Finder"

# Lock the screen (when going AFK)
alias afk='pmset displaysleepnow'

# Open iOS Simulator
alias ios='open "$(xcode-select -p)/Applications/Simulator.app"'

# Open files/directories – without arguments opens current directory in Finder
function o() {
  if [ $# -eq 0 ]; then
    open .
  else
    open "$@"
  fi
}

# GNU ls from coreutils (as on Linux), so `ll` works the same everywhere
alias ls="gls --color"

# Get public IP or resolve a domain. macOS only: on Linux it would hide
# iproute2's `ip`
function ip() {
  if [[ -n "$1" ]]; then
    # keep only addresses: some resolvers add CNAME or RRSIG (DNSSEC) lines
    dig +short "$1" | grep -E '^[0-9.]+$' | tail -n 1
  else
    curl -s ipinfo.io/ip && echo
  fi
}

battery() {
  local raw percent state time_left
  raw=$(pmset -g batt)
  percent=$(echo "$raw" | grep -o '[0-9]*%' | head -1 | tr -d '%')
  state=$(echo "$raw"   | awk 'NR==2 {gsub(/;/,""); print $4}')
  time_left=$(echo "$raw" | awk 'NR==2 {gsub(/;/,""); print $5}')

  [[ -z "$percent" ]] && { print "Battery info unavailable"; return 1; }

  local ioreg watts charger_v charger_a charger_line
  ioreg=$(ioreg -rc AppleSmartBattery)
  charger_line=$(echo "$ioreg" | grep '"ChargerData"')
  charger_v=$(echo "$charger_line" | grep -o '"ChargingVoltage"=[0-9]*' | grep -o '[0-9]*$')
  charger_a=$(echo "$charger_line" | grep -o '"ChargingCurrent"=[0-9]*'  | grep -o '[0-9]*$')

  if [[ -n "$charger_v" && -n "$charger_a" && "$charger_a" != "0" ]]; then
    watts=$(awk "BEGIN {printf \"%.0f\", ($charger_v * $charger_a) / 1000000}")
  else
    watts="?"
  fi

  local color
  if   (( percent > 60 )); then color="%F{green}"
  elif (( percent > 20 )); then color="%F{yellow}"
  else                          color="%F{red}"
  fi

  local bar="" i bar_width=30
  local filled=$(( percent * bar_width / 100 ))
  local empty=$(( bar_width - filled ))
  for (( i = 0; i < filled; i++ )); do bar+="${color}▄%f"; done
  for (( i = 0; i < empty;  i++ )); do bar+="%F{black}▄%f"; done

  print -P "${color}● ${percent}%%%f  ──  ${state}  ──  %F{blue}${time_left}%f  ──  %F{cyan}${watts}W%f"
  print -P "$bar"
}
