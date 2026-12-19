# Strip com.apple.quarantine from unsigned binaries (ntm, am) before exec,
# so Gatekeeper's "could not verify ... free of malware" popup never fires
# after a fresh install/upgrade. Idempotent; no-op once stripped.

_strip_quarantine() {
  local bin="$1"
  [[ -z "$bin" || ! -e "$bin" ]] && return 0
  /usr/bin/xattr -p com.apple.quarantine "$bin" &>/dev/null || return 0
  /usr/bin/xattr -d com.apple.quarantine "$bin" &>/dev/null
}

ntm() {
  local real
  real="${$(whence -p ntm):A}"
  _strip_quarantine "$real"
  command ntm "$@"
}

am() {
  local real
  real="${$(whence -p am):A}"
  _strip_quarantine "$real"
  command am "$@"
}
