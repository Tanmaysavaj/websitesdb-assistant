# routes.awk — heuristic extraction of Echo route registrations from one Go file (POSIX awk).
# Output records (tab-separated):
#   ECHO      <line> <var>                          var := echo.New()
#   GROUP     <line> <var> <parent> <prefix>        var := parent.Group("prefix", ...)
#   MW        <line> <receiver> <identifier>        receiver.Use(identifier(...))
#   ROUTE     <line> <receiver> <verb> <path> <handler> <route-middleware:yes|no>
#   UNPARSED  <line> <reason>
#   COMMENTED <line>
# Only identifiers and route path literals are emitted. Middleware arguments and any other
# source text are never printed (app.go contains configuration that must not be exposed).
BEGIN { OFS = "\t"; VERBS = "GET|POST|PUT|DELETE|PATCH|HEAD|OPTIONS|CONNECT|TRACE|Any|Match|Add" }
{ sub(/\r$/, ""); L[NR] = $0 }
END {
  for (i = 1; i <= NR; i++) {
    s = L[i]
    if (s ~ /^[ \t]*\/\//) continue
    if (match(s, /[A-Za-z_][A-Za-z0-9_]*[ \t]*:?=[ \t]*echo\.New\(\)/)) {
      v = substr(s, RSTART, RLENGTH); sub(/[ \t]*:?=.*/, "", v); KNOWN[v] = 1; print "ECHO", i, v
    }
    if (match(s, /[A-Za-z_][A-Za-z0-9_]*[ \t]*:?=[ \t]*[A-Za-z_][A-Za-z0-9_]*\.Group\("[^"]*"/)) {
      t = substr(s, RSTART, RLENGTH)
      v = t; sub(/[ \t]*:?=.*/, "", v)
      par = t; sub(/^[^=]*=[ \t]*/, "", par); sub(/\.Group.*/, "", par)
      pre = t; sub(/^[^"]*"/, "", pre); sub(/"$/, "", pre)
      if (pre !~ /^[A-Za-z0-9_.\/:*{}-]*$/) { print "UNPARSED", i, "unexpected characters in group prefix"; continue }
      KNOWN[v] = 1; print "GROUP", i, v, par, pre
    } else if (s ~ /\.Group\(/) print "UNPARSED", i, "group definition not parsed"
  }
  RE = "[A-Za-z_][A-Za-z0-9_]*\\.(" VERBS ")\\("
  for (i = 1; i <= NR; i++) {
    s = L[i]
    if (s ~ /^[ \t]*\/\//) { if (s ~ RE) print "COMMENTED", i; continue }
    if (match(s, /[A-Za-z_][A-Za-z0-9_]*\.Use\(/)) {
      u = substr(s, RSTART); recv = u; sub(/\..*/, "", recv)
      if (recv in KNOWN) {
        a = u; sub(/^[^(]*\(/, "", a)
        if (match(a, /^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)?/)) print "MW", i, recv, substr(a, 1, RLENGTH)
        else print "UNPARSED", i, "middleware registration not parsed"
      }
      continue
    }
    if (!match(s, RE)) continue
    call = substr(s, RSTART)
    recv = call; sub(/\..*/, "", recv)
    verb = call; sub(/^[^.]*\./, "", verb); sub(/\(.*/, "", verb)
    if (!(recv in KNOWN)) {
      if (verb ~ /^(GET|POST|PUT|DELETE|PATCH)$/) print "UNPARSED", i, "route-like call on unrecognised receiver"
      continue
    }
    if (verb ~ /^(Match|Add)$/) { print "UNPARSED", i, verb " registration not parsed"; continue }
    rest = call; sub(/^[^(]*\(/, "", rest)
    if (rest !~ /^"[^"]*"[ \t]*,[ \t]*[A-Za-z_][A-Za-z0-9_.]*/) { print "UNPARSED", i, "unexpected argument shape"; continue }
    path = rest; sub(/^"/, "", path); sub(/".*/, "", path)
    h = rest; sub(/^"[^"]*"[ \t]*,[ \t]*/, "", h)
    match(h, /^[A-Za-z_][A-Za-z0-9_.]*/); hand = substr(h, 1, RLENGTH)
    after = substr(h, RLENGTH + 1); sub(/^[ \t]*/, "", after)
    rmw = "no"
    if (after ~ /^,/) rmw = "yes"
    else if (after !~ /^\)[ \t]*(\/\/.*)?$/) { print "UNPARSED", i, "unexpected trailing text"; continue }
    if (path !~ /^[A-Za-z0-9_.\/:*{}-]*$/) { print "UNPARSED", i, "unexpected characters in path"; continue }
    print "ROUTE", i, recv, verb, path, hand, rmw
  }
}
