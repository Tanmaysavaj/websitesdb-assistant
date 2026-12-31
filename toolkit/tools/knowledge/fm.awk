# fm.awk — parse the front-matter subset used by knowledge documents (POSIX awk).
# Output, one record per line (tab-separated):
#   S <key> <value>   scalar   "key: value"
#   L <key> <item>    list     "key: [a, b]" or block items "  - item"
# Values may be bare, '...' ('' escapes ') or "..." (\" escapes "). Bare values drop " # comments".
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function unq(s,   c, e) {
  s = trim(s); c = substr(s, 1, 1); e = substr(s, length(s), 1)
  if (length(s) >= 2 && c == Q && e == Q) { s = substr(s, 2, length(s) - 2); gsub(Q Q, Q, s); return s }
  if (length(s) >= 2 && c == "\"" && e == "\"") { s = substr(s, 2, length(s) - 2); gsub(/\\"/, "\"", s); return s }
  sub(/[ \t]+#.*$/, "", s)
  return s
}
BEGIN { Q = "\047"; OFS = "\t" }
{ sub(/\r$/, "") }
NR == 1 { if ($0 != "---") exit; next }
$0 == "---" { exit }
/^[ \t]*#/ { next }
/^[A-Za-z_][A-Za-z0-9_]*:[ \t]*$/ { lk = $0; sub(/:.*/, "", lk); next }
/^[ \t]+-[ \t]/ { it = $0; sub(/^[ \t]+-[ \t]+/, "", it); if (lk != "") print "L", lk, unq(it); next }
/^[A-Za-z_][A-Za-z0-9_]*:/ {
  k = $0; sub(/:.*/, "", k); v = $0; sub(/^[^:]*:/, "", v); v = trim(v); lk = ""
  if (v ~ /^\[.*\]$/) {
    v = substr(v, 2, length(v) - 2); n = split(v, a, ",")
    for (i = 1; i <= n; i++) { x = unq(a[i]); if (x != "") print "L", k, x }
  } else print "S", k, unq(v)
  next
}
