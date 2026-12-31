# fecalls.awk — heuristic extraction of frontend HTTP calls from one source file (POSIX awk).
# Usage: awk -v FILE=<path> -f fecalls.awk
# Recognised clients: `$api(...)` / `$api.raw(...)` (Nuxt plugin, baseURL applies) and direct
# `$fetch(...)` (absolute path, no baseURL).
# Output records (tab-separated):
#   CALL     <file> <line> <method> <kind> <path> <function> <client>
#   REF      <file> <line>              $api referenced but not called here
#   UNPARSED <file> <line> <reason>
# kind: static | template | dynamic, with "-raw" for $api.raw. Template expressions ${...} are
# emitted as {}; dynamic paths as "-". The method defaults to GET when no method option is present
# and is "?" when it is not a string literal. Source text is never emitted verbatim.
function lineof(p,   k) { k = 1; while (k < NL && LS[k + 1] <= p) k++; return k }
function fnat(ln,   k) { for (k = ln; k >= 1; k--) if (k in FN) return FN[k]; return "-" }
function scan(TOK, CLIENT,   n, tl, pos, k, p, q, ln, sfx, d, ok, j, ch, open, c, kind, path, e, inq, cend, body, m, r) {
  n = length(S); tl = length(TOK); pos = 1
  while ((k = index(substr(S, pos), TOK)) > 0) {
    p = pos + k - 1; pos = p + tl; ln = lineof(p); sfx = ""
    if (p > 1 && substr(S, p - 1, 1) ~ IDCH) continue
    q = p + tl
    if (substr(S, q, 1) ~ IDCH) continue
    if (substr(S, q, 1) == ".") {
      if (CLIENT == "$api" && substr(S, q, 4) == ".raw" && substr(S, q + 4, 1) !~ IDCH) { q += 4; sfx = "-raw" }
      else { if (CLIENT == "$api") print "REF", FILE, ln; continue }
    }
    if (substr(S, q, 1) == "<") {
      d = 0; ok = 0
      for (j = q; j <= n && j < q + 400; j++) {
        ch = substr(S, j, 1)
        if (ch == "<") d++
        else if (ch == ">" && substr(S, j - 1, 1) != "=") { d--; if (d == 0) { ok = 1; break } }
      }
      if (!ok) { print "UNPARSED", FILE, ln, "generic type argument not closed"; continue }
      q = j + 1
    }
    while (q <= n && substr(S, q, 1) ~ /[ \t\n]/) q++
    if (substr(S, q, 1) != "(") { if (CLIENT == "$api") print "REF", FILE, ln; continue }
    open = q; q++
    while (q <= n && substr(S, q, 1) ~ /[ \t\n]/) q++
    c = substr(S, q, 1); kind = "dynamic"; path = "-"
    if (c == "\"" || c == Q || c == "`") {
      e = index(substr(S, q + 1), c)
      if (e == 0) { print "UNPARSED", FILE, ln, "unterminated path literal"; continue }
      path = substr(S, q + 1, e - 1); kind = (c == "`") ? "template" : "static"
      while (match(path, /\$\{[^}]*\}/)) path = substr(path, 1, RSTART - 1) "{}" substr(path, RSTART + RLENGTH)
      if (path ~ /\n/ || path !~ /^[A-Za-z0-9_.\/:{}?=&%,+-]*$/) { print "UNPARSED", FILE, ln, "path literal not parsed"; continue }
    }
    d = 0; inq = ""; cend = 0
    for (j = open; j <= n && j < open + 4000; j++) {
      ch = substr(S, j, 1)
      if (inq != "") { if (ch == "\\") { j++; continue }; if (ch == inq) inq = ""; continue }
      if (ch == "\"" || ch == Q || ch == "`") { inq = ch; continue }
      if (ch == "(" || ch == "[" || ch == "{") d++
      else if (ch == ")" || ch == "]" || ch == "}") { d--; if (d == 0) { cend = j; break } }
    }
    if (!cend) { print "UNPARSED", FILE, ln, "call not closed"; continue }
    body = substr(S, open, cend - open + 1); m = "GET"
    if (match(body, MLIT)) {
      r = substr(body, RSTART + RLENGTH)
      if (match(r, /^[A-Za-z]+/)) m = toupper(substr(r, 1, RLENGTH)); else m = "?"
    } else if (match(body, MANY)) m = "?"
    print "CALL", FILE, ln, m, kind sfx, path, fnat(ln), CLIENT
  }
}
BEGIN { OFS = "\t"; Q = "\047"; S = ""; IDCH = "[A-Za-z0-9_$]"
  MLIT = "(^|[^A-Za-z0-9_$])method[ \t\n]*:[ \t\n]*[\"" Q "`]"
  MANY = "(^|[^A-Za-z0-9_$])method[ \t\n]*[:,}]" }
{
  sub(/\r$/, ""); NL = NR; LS[NR] = length(S) + 1; S = S $0 "\n"
  if (match($0, /function[ \t]+[A-Za-z_$][A-Za-z0-9_$]*/)) {
    f = substr($0, RSTART, RLENGTH); sub(/^function[ \t]+/, "", f); FN[NR] = f
  } else if (match($0, /(const|let|var)[ \t]+[A-Za-z_$][A-Za-z0-9_$]*[ \t]*=[ \t]*(async[ \t]*)?(\(|function)/)) {
    f = substr($0, RSTART, RLENGTH); sub(/^(const|let|var)[ \t]+/, "", f); sub(/[ \t]*=.*/, "", f); FN[NR] = f
  }
}
END { scan("$api", "$api"); scan("$fetch", "$fetch") }
