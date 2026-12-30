#!/bin/sh
set -eu
cfg="${CLIPROXYAPI_CONFIG_PATH:-/CLIProxyAPI/config.yaml}"
tmp="$(mktemp /tmp/cliproxyapi-config.XXXXXX)"
trap 'rm -f "$tmp"' EXIT INT TERM
awk '
function yaml_quote(s,    i, c, out) {
  out = "\""
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (c == "\\") out = out "\\\\"
    else if (c == "\"") out = out "\\\""
    else if (c == "\r") out = out "\\r"
    else if (c == "\n") out = out "\\n"
    else if (c == "\t") out = out "\\t"
    else out = out c
  }
  return out "\""
}
function replace_literal(line, tok, rep,    pos) {
  pos = index(line, tok)
  if (pos > 0) {
    return substr(line, 1, pos - 1) rep substr(line, pos + length(tok))
  }
  return line
}
BEGIN {
  api_key = yaml_quote(ENVIRON["CLIPROXYAPI_API_KEY"])
  mgmt_key = yaml_quote(ENVIRON["CLIPROXYAPI_MANAGEMENT_KEY"])
  raw_allow = tolower(ENVIRON["CLIPROXYAPI_ALLOW_REMOTE"])
  allow_val = (raw_allow == "true" || raw_allow == "1") ? "true" : "false"
  in_api_keys = 0
  in_rm = 0
}
{
  line = $0
  if (line ~ /^[ \t]*api-keys:[ \t]*(#.*)?$/) {
    in_api_keys = 1
    in_rm = 0
    print line
    next
  }
  if (line ~ /^[ \t]*remote-management:[ \t]*(#.*)?$/) {
    in_rm = 1
    in_api_keys = 0
    print line
    next
  }
  if (line ~ /^[^ \t#-]/) {
    in_api_keys = 0
    in_rm = 0
  } else if (line ~ /^-/) {
    in_rm = 0
  }
  if (in_api_keys && index(line, "\"__CLIPROXYAPI_API_KEY__\"") > 0) {
    print replace_literal(line, "\"__CLIPROXYAPI_API_KEY__\"", api_key)
    next
  }
  if (in_rm && line ~ /^[ \t]+secret-key:[ \t]*/ && index(line, "\"__CLIPROXYAPI_MANAGEMENT_KEY__\"") > 0) {
    print replace_literal(line, "\"__CLIPROXYAPI_MANAGEMENT_KEY__\"", mgmt_key)
    next
  }
  if (in_rm && line ~ /^[ \t]+allow-remote:[ \t]*/) {
    match(line, /^[ \t]+/)
    indent = substr(line, RSTART, RLENGTH)
    print indent "allow-remote: " allow_val
    next
  }
  print line
}
' "$cfg" > "$tmp"
if ! cmp -s "$tmp" "$cfg"; then
  cat "$tmp" > "$cfg"
fi
rm -f "$tmp"
trap - EXIT INT TERM
exec "${CLIPROXYAPI_BIN:-./CLIProxyAPI}"
