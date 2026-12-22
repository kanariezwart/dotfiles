#!/bin/zsh

# Simple calculator – pure zsh float math, no bc needed
# `^` means power (as in bc); math functions use full names: sqrt, sin, log, …
function calc() {
  emulate -L zsh
  setopt extended_glob force_float  # force_float: 1/3 is 0.333…, not 0
  zmodload zsh/mathfunc
  local result
  result=$(( ${*//\^/**} )) || return 1
  result=$(printf '%.10f' "$result")
  result=${result%%0##}             # remove trailing zeros…
  result=${result%.}                # …and a trailing dot
  [[ $result == -0 ]] && result=0
  print -r -- "$result"
}

# Create a new directory and enter it
function mkd() {
  mkdir -p "$@" && cd "$@" || return 1
}

# Create a .tar.gz archive, using `zopfli`, `pigz` or `gzip` for compression
function targz() {
  local tmpFile="${*%/}.tar"
  tar -cvf "${tmpFile}" --exclude=".DS_Store" "${@}" || return 1

  local size
  size=$(stat -c%s "${tmpFile}" 2>/dev/null || stat -f%z "${tmpFile}" 2>/dev/null)

  local cmd=""
  if (( size < 52428800 )) && hash zopfli 2>/dev/null; then
    # the .tar file is smaller than 50 MB and Zopfli is available; use it
    cmd="zopfli"
  elif hash pigz 2>/dev/null; then
    cmd="pigz"
  else
    cmd="gzip"
  fi

  echo "Compressing .tar using \`${cmd}\`…"
  "${cmd}" -v "${tmpFile}" || return 1
  [[ -f "${tmpFile}" ]] && rm "${tmpFile}"
  echo "${tmpFile}.gz created successfully."
}

# Determine size of a file or total size of a directory
function fs() {
  local arg
  du -b /dev/null &>/dev/null && arg=-sbh || arg=-sh
  du $arg -- "${@:-.}"
}

# Run `dig` and display the most useful info
function digga() {
  dig +nocmd "$1" any +multiline +noall +answer
}

# UTF-8-encode a string of Unicode symbols
function escape() {
  emulate -L zsh
  setopt no_multibyte  # index the string by byte, not by character
  local IFS= i
  local str="$*"  # join all arguments without separator
  for (( i = 1; i <= $#str; i++ )); do
    printf '\\x%02X' "'${str[i]}"
  done
  # print a newline unless we're piping the output to another program
  if [ -t 1 ]; then
    echo "" # newline
  fi
}

# Show all the names (CNs and SANs) listed in the SSL certificate
# for a given domain
function getcertnames() {
  if [ -z "${1}" ]; then
    echo "ERROR: No domain specified."
    return 1
  fi

  local domain="${1}"
  echo "Testing ${domain}…"
  echo "" # newline

  local tmp
  tmp=$(echo -e "GET / HTTP/1.0\nEOT" | openssl s_client -connect "${domain}:443" 2>&1)

  if [[ "${tmp}" = *"-----BEGIN CERTIFICATE-----"* ]]; then
    local certText
    certText=$(echo "${tmp}" | openssl x509 -text -certopt \
      "no_header, no_serial, no_version, no_signame, no_validity, no_issuer, no_pubkey, no_sigdump, no_aux")
    echo "Common Name:"
    echo "" # newline
    echo "${certText}" | grep "Subject:" | sed -e "s/^.*CN=//"
    echo "" # newline
    echo "Subject Alternative Name(s):"
    echo "" # newline
    echo "${certText}" | grep -A 1 "Subject Alternative Name:" \
      | sed -e "2s/DNS://g" -e "s/ //g" | tr "," "\n" | tail -n +2
    return 0
  else
    echo "ERROR: Certificate not found."
    return 1
  fi
}

# Update zcomet plugins
function update_zcomet() {
  zcomet self-update
  zcomet update
  exec zsh
}

# Update Homebrew and all packages (macOS only). Without bottles every upgrade
# builds from source: show what's coming, and build on 2 cores at the lowest
# priority. caffeinate -i: idle sleep would pause a long build for hours.
# Pinned formulae (make brew-pin) are left alone.
function update_brew() {
  brew update || return
  brew outdated
  HOMEBREW_MAKE_JOBS=2 caffeinate -i nice -n 19 brew upgrade -y --greedy \
    && brew cleanup \
    && brew autoremove
}

# Update the tools from make tools: rust, cargo-binstall tools, deno, node, pipx tools
function update_tools() {
  if command -v rustup >/dev/null; then
    rustup update
    sed 's/#.*//' "$DOTFILES/install/cargo.txt" \
      | xargs cargo binstall --no-confirm cargo-binstall
  fi
  command -v deno >/dev/null && deno upgrade
  command -v fnm >/dev/null && fnm install --lts && fnm default lts-latest
  command -v pipx >/dev/null && pipx upgrade-all
}

# Full system update: macOS software + brew + tools + zcomet
function update() {
  # request sudo upfront and keep it alive
  sudo -v
  while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
  local keepalive=$!

  if [[ "$(uname)" == "Darwin" ]]; then
    sudo softwareupdate -i -a
    update_brew
  fi
  update_tools
  # stop keep-alive before update_zcomet execs a new shell (same $$)
  kill "$keepalive" 2>/dev/null
  update_zcomet
}

# Get public IP or resolve a domain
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

mp3yoto() {
  if ! command -v ffmpeg >/dev/null; then
    echo "Error: ffmpeg not found (install with: brew install ffmpeg)" >&2
    return 1
  fi

  # null_glob: no error when there are no mp3s; numeric_glob_sort: 2 before 10
  setopt local_options null_glob numeric_glob_sort

  local dir naam uit lijst f p
  dir=$(pwd -P)
  naam="${dir##*/}"
  uit="${1:-$naam.mp3}"

  local -a files=()
  for f in *.mp3; do
    [[ "$f" == "$uit" ]] || files+=("$f")
  done
  if (( ${#files[@]} < 2 )); then
    echo "Error: fewer than two mp3 files in this folder." >&2
    return 1
  fi

  lijst=$(mktemp -t mp3yoto) || { echo "Error: could not create temporary file." >&2; return 1; }
  for f in "${files[@]}"; do
    p=$(printf '%s' "$dir/$f" | sed "s/'/'\\\\''/g")
    printf "file '%s'\n" "$p"
  done > "$lijst"

  ffmpeg -hide_banner -f concat -safe 0 -i "$lijst" -i "${files[@]:0:1}" \
    -map 0:a -map '1:v?' -c:a libmp3lame -b:a 128k -c:v copy \
    -map_metadata 1 -metadata title="$naam" -metadata track= \
    -id3v2_version 3 \
    -metadata:s:v title="Album cover" -metadata:s:v comment="Cover (front)" \
    "$uit"
  local rc=$?
  rm -f "$lijst"
  return $rc
}

