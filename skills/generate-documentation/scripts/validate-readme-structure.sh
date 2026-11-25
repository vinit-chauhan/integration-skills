#!/usr/bin/env bash
#
# validate-readme-structure.sh
#
# Static structure validator for Elastic integration package documentation.
# Checks <package root>/_dev/build/docs/<doc file> against the structure of
# package-docs-readme.md.tmpl and against the package contents.
#
# Requires only bash, awk, and grep. Works with bash 3.2 and BSD awk.
#
# Exit codes:
#   0  no critical or major findings
#   1  at least one critical or major finding
#   2  usage error, or the package or document was not found

set -u

usage() {
  cat <<'EOF'
Usage: validate-readme-structure.sh <package-root> [doc-file]

  package-root  Directory containing the package manifest.yml
  doc-file      File name in _dev/build/docs/ (default: README.md)

Prints one finding per line:
  [CRITICAL|MAJOR|MINOR] line N: message
followed by a summary line. Exits 1 on any critical or major finding.
EOF
}

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  usage >&2
  exit 2
fi

case "$1" in
  -h|--help)
    usage
    exit 0
    ;;
esac

pkg_root="${1%/}"
doc_file="${2:-README.md}"
manifest="$pkg_root/manifest.yml"
doc="$pkg_root/_dev/build/docs/$doc_file"

if [ ! -f "$manifest" ]; then
  echo "error: no manifest.yml in '$pkg_root' (not a package root)" >&2
  exit 2
fi
if [ ! -f "$doc" ]; then
  echo "error: document not found: $doc" >&2
  exit 2
fi

# --- Package facts ----------------------------------------------------------

# Package title: top-level "title:" in manifest.yml, unquoted.
pkg_title="$(awk '
  /^title:/ {
    sub(/^title:[ \t]*/, "")
    sub(/\r$/, "")
    sub(/[ \t]+#.*$/, "")
    sub(/[ \t]+$/, "")
    if ($0 ~ /^".*"$/ || $0 ~ /^\047.*\047$/) $0 = substr($0, 2, length($0) - 2)
    print
    exit
  }' "$manifest")"

# Data streams as "name:hasSampleEvent" pairs separated by spaces.
data_streams=""
if [ -d "$pkg_root/data_stream" ]; then
  for ds_dir in "$pkg_root"/data_stream/*/; do
    [ -d "$ds_dir" ] || continue
    ds_name="$(basename "$ds_dir")"
    has_event=0
    [ -f "$ds_dir/sample_event.json" ] && has_event=1
    data_streams="$data_streams$ds_name:$has_event "
  done
fi

# Agentless: an "enabled: true" nested under an "agentless:" key.
agentless="$(awk '
  function indent(s) { match(s, /^ */); return RLENGTH }
  /^[ \t]*#/ { next }
  /^[ \t]*$/ { next }
  in_block {
    if (indent($0) <= block_indent) in_block = 0
    else if ($0 ~ /^[ \t]*enabled:[ \t]*["\047]?true["\047]?[ \t\r]*(#.*)?$/) found = 1
  }
  /^[ \t]*agentless:[ \t\r]*(#.*)?$/ { in_block = 1; block_indent = indent($0) }
  END { print found + 0 }' "$manifest")"

# API-based inputs make the "API usage" subsection recommended.
api_inputs=0
if grep -Eq '^[[:space:]]*-?[[:space:]]*type:[[:space:]]*["'\'']?(httpjson|http_endpoint|cel|aws-s3|gcs|azure-blob)["'\'']?[[:space:]]*(#.*)?$' "$manifest"; then
  api_inputs=1
fi

# --- Document checks --------------------------------------------------------

V_TITLE="$pkg_title" V_DATA_STREAMS="$data_streams" V_AGENTLESS="$agentless" \
V_API_INPUTS="$api_inputs" V_DOC="$doc" awk '
function report(sev, line, msg) {
  printf "[%s] %s%s\n", sev, (line > 0 ? "line " line ": " : ""), msg
  count[sev]++
}
function trim(s) {
  sub(/^[ \t]+/, "", s)
  sub(/[ \t]+$/, "", s)
  return s
}
# Heading text without the leading #s and without a trailing [anchor-id].
function heading_text(s) {
  sub(/^#+[ \t]+/, "", s)
  s = trim(s)
  sub(/[ \t]*\[[^]]+\]$/, "", s)
  return trim(s)
}
function looks_like_shell_comment(s) {
  return (s ~ /^(Test|Check|Send|Run|Start|Stop|Create|Delete|Install|Configure|Verify|Enable|Disable)[ \t]/ \
    || s ~ /^[a-z_]+[ \t]*=/ \
    || s ~ /^(if|for|while|case|then)/ \
    || s ~ /^(echo|cat|grep|curl|nc|netstat|ss|sudo|chmod|chown)[ \t]/ \
    || s ~ /^On the/)
}

BEGIN {
  title = ENVIRON["V_TITLE"]
  expected_h1 = title " Integration for Elastic"
  agentless = ENVIRON["V_AGENTLESS"] + 0
  api_inputs = ENVIRON["V_API_INPUTS"] + 0

  # Required sections, from package-docs-readme.md.tmpl.
  # Keep in sync with references/package-docs-readme.md.tmpl.
  nreq = 7
  req[1] = "Overview"
  req[2] = "What data does this integration collect?"
  req[3] = "What do I need to use this integration?"
  req[4] = "How do I deploy this integration?"
  req[5] = "Troubleshooting"
  req[6] = "Performance and scaling"
  req[7] = "Reference"
  sub_req[1] = "Compatibility|How it works"
  sub_req[2] = "Supported use cases"
  sub_req[3] = ""
  sub_req[4] = "Agent-based deployment|Set up steps in <product>|Set up steps in Kibana|Validation"
  sub_req[5] = ""
  sub_req[6] = ""
  sub_req[7] = "Inputs used|Vendor documentation links|Data streams"
  for (i = 1; i <= nreq; i++) req_index[tolower(req[i])] = i

  ntc = 5
  tc[1] = "Vendor-Specific Issues"; tc_fix[1] = "Vendor-specific issues"
  tc[2] = "Log File Input";         tc_fix[2] = "Log file input"
  tc[3] = "TCP/Syslog Input";       tc_fix[3] = "TCP/Syslog input"
  tc[4] = "UDP/Syslog Input";       tc_fix[4] = "UDP/Syslog input"
  tc[5] = "API/HTTP JSON Input";    tc_fix[5] = "API/HTTP JSON input"

  in_code = 0
  prev_level = 0
  last_req_seen = 0
}

{ sub(/\r$/, "") }

# --- Fenced code blocks ---
/^[ \t]*```/ {
  if (!in_code) {
    in_code = 1
    fence_line = NR
    code_lines = 0
    lang = $0
    sub(/^[ \t]*```/, "", lang)
    if (trim(lang) == "")
      report("MINOR", NR, "Code block without language specification. Add one after the opening fence, for example ```yaml")
  } else {
    in_code = 0
    if (code_lines == 0)
      report("CRITICAL", fence_line, "Empty code block. Add content or remove it")
  }
  next
}
in_code {
  if ($0 !~ /^[ \t]*$/) code_lines++
  next
}

# --- Headings ---
/^#+[ \t]/ {
  match($0, /^#+/)
  level = RLENGTH
  if (level <= 6) {
    text = heading_text($0)
    lower = tolower(text)
    nheadings++

    if (nheadings == 1 && level != 1)
      report("MAJOR", NR, "Document should start with a single # heading (H1)")
    if (prev_level > 0 && level > prev_level + 1)
      report("MAJOR", NR, "Heading level jumps from H" prev_level " to H" level ": \"" text "\". Use sequential heading levels")
    prev_level = level

    if (level == 1) {
      h1_count++
      if (h1_count == 1) { first_h1 = text; first_h1_line = NR }
      if (text != expected_h1 && looks_like_shell_comment(text))
        report("CRITICAL", NR, "Shell comment parsed as H1 heading: \"# " text "\". Move it inside a ```bash code block")
    } else if (level == 2) {
      cur_h2 = lower
      if (!(lower in h2_count)) { h2_order[++nh2] = lower; h2_name[lower] = text; h2_line[lower] = NR }
      h2_count[lower]++
      if (lower in req_index) {
        if (req_index[lower] < last_req_seen)
          report("MAJOR", NR, "Section \"## " text "\" is out of order. Expected order follows the template")
        else
          last_req_seen = req_index[lower]
      }
    } else if (level == 3) {
      if (!(lower in h3_count)) { h3_order[++nh3] = lower; h3_name[lower] = text }
      h3_count[lower]++
      h3_under[cur_h2 SUBSEP lower] = 1
      if (lower ~ /^set up steps in / && lower != "set up steps in kibana")
        vendor_setup[cur_h2] = 1
      if (lower == "elastic managed enabled integration") { agentless_headings++; agentless_parent = cur_h2 }
      if (lower == "agentless deployment")
        report("MAJOR", NR, "Legacy heading \"### Agentless deployment\". Use \"### Elastic Managed enabled integration\"")
      for (i = 1; i <= ntc; i++) {
        if (index(text, tc[i]) > 0) {
          report("MINOR", NR, "Heading \"" text "\" should use sentence case: \"" tc_fix[i] "\"")
          break
        }
      }
    }
  }
}

# --- Links ---
/\[[^]]*\][ \t]+\(/ {
  report("MAJOR", NR, "Malformed markdown link (space between ] and ( )")
}
/\[[^]]+\]\(#[^)]+\)/ {
  report("CRITICAL", NR, "Anchor link found. These break when published; refer to the section by name instead")
}
index($0, "docs-content://") > 0 {
  report("CRITICAL", NR, "docs-content:// link found. Use a full https://www.elastic.co/... URL")
}

# --- Leftover template content ---
index($0, "{{/*") > 0 || index($0, "*/}}") > 0 {
  report("MAJOR", NR, "Leftover template comment ({{/* ... */}}). Remove the instruction text")
}
index($0, "{[") > 0 {
  report("CRITICAL", NR, "Unresolved template variable ({[ ... ]}). Replace it with the package value")
}
index($0, "www.vendor.com/documentation") > 0 {
  report("MAJOR", NR, "Template placeholder link (www.vendor.com). Replace it with a real link or remove it")
}
tolower($0) ~ /[{]data stream name[}]/ || index($0, "generatedHeader") > 0 {
  report("MAJOR", NR, "Leftover template placeholder. Replace or remove it")
}
index($0, "INFORMATION NOT AVAILABLE") > 0 { placeholders++ }

# --- Template functions ---
/[{][{]-?[ \t]*inputDocs[ \t]*-?[}][}]/ { has_input_docs = 1 }
{
  rest = $0
  while (match(rest, /[{][{]-?[ \t]*(fields|event)[ \t]+"[^"]+"/)) {
    token = substr(rest, RSTART, RLENGTH)
    rest = substr(rest, RSTART + RLENGTH)
    name = token
    sub(/^[^"]*"/, "", name)
    sub(/"$/, "", name)
    kind = token
    sub(/^[{][{]-?[ \t]*/, "", kind)
    kind = (substr(kind, 1, 6) == "fields") ? "fields" : "event"
    if (!((kind SUBSEP name) in fn_line)) fn_line[kind SUBSEP name] = NR
    if (!(name in fn_name_seen)) { fn_name_seen[name] = 1; fn_names[++nfn] = name }
  }
}

END {
  if (in_code)
    report("CRITICAL", fence_line, "Code block is never closed")

  if (nheadings == 0) {
    report("CRITICAL", 0, "No headings found in document")
  } else {
    if (h1_count > 1)
      report("CRITICAL", 0, "Multiple H1 titles found (" h1_count "). The document should have exactly one title")
    if (h1_count >= 1 && title != "" && first_h1 != expected_h1)
      report("MAJOR", first_h1_line, "Title should be \"# " expected_h1 "\"")
  }

  # Required sections and subsections.
  for (i = 1; i <= nreq; i++) {
    key = tolower(req[i])
    if (!(key in h2_count)) {
      report("CRITICAL", 0, "Missing required section: \"## " req[i] "\"")
      continue
    }
    if (sub_req[i] == "") continue
    n = split(sub_req[i], subs, "|")
    for (j = 1; j <= n; j++) {
      if (subs[j] == "Set up steps in <product>") {
        if (!(key in vendor_setup))
          report("MAJOR", h2_line[key], "Missing required subsection \"### Set up steps in " (title != "" ? title : "<product>") "\" under \"## " req[i] "\"")
      } else if (!((key SUBSEP tolower(subs[j])) in h3_under)) {
        report("MAJOR", h2_line[key], "Missing required subsection \"### " subs[j] "\" under \"## " req[i] "\"")
      }
    }
  }

  # Duplicates.
  for (i = 1; i <= nh2; i++) {
    key = h2_order[i]
    if (h2_count[key] > 1)
      report("CRITICAL", 0, "Duplicate section \"## " h2_name[key] "\" found " h2_count[key] " times")
  }
  for (i = 1; i <= nh3; i++) {
    key = h3_order[i]
    if (h3_count[key] > 3)
      report("MAJOR", 0, "Subsection \"### " h3_name[key] "\" appears " h3_count[key] " times. Consolidate duplicate content")
  }

  # Recommended sections.
  if (api_inputs && !("api usage" in h3_count))
    report("MINOR", 0, "Package uses API-based inputs. Consider adding \"### API usage\" under \"## Reference\"")

  # Elastic Managed (agentless) subsection.
  if (agentless && agentless_headings == 0)
    report("MAJOR", 0, "Agentless is enabled in manifest.yml but \"### Elastic Managed enabled integration\" is missing")
  if (!agentless && agentless_headings > 0)
    report("MAJOR", 0, "\"### Elastic Managed enabled integration\" is present but agentless is not enabled in manifest.yml")
  if (agentless_headings > 1)
    report("MAJOR", 0, "\"### Elastic Managed enabled integration\" appears " agentless_headings " times")

  # Template functions against the package contents.
  if (!has_input_docs)
    report("MAJOR", 0, "Missing {{ inputDocs }} under \"### Inputs used\"")

  nds = split(ENVIRON["V_DATA_STREAMS"], ds_list, " ")
  for (i = 1; i <= nds; i++) {
    split(ds_list[i], parts, ":")
    name = parts[1]
    known[name] = 1
    if (!(("fields" SUBSEP name) in fn_line))
      report("MAJOR", 0, "Missing {{ fields \"" name "\" }} for data stream \"" name "\"")
    has_event = (("event" SUBSEP name) in fn_line)
    if (parts[2] == "1" && !has_event)
      report("MAJOR", 0, "Missing {{ event \"" name "\" }}: data stream \"" name "\" has a sample_event.json")
    if (parts[2] != "1" && has_event)
      report("MAJOR", fn_line["event" SUBSEP name], "{{ event \"" name "\" }} used but data stream \"" name "\" has no sample_event.json")
  }
  for (i = 1; i <= nfn; i++) {
    name = fn_names[i]
    if (!(name in known)) {
      line = (("fields" SUBSEP name) in fn_line) ? fn_line["fields" SUBSEP name] : fn_line["event" SUBSEP name]
      report("CRITICAL", line, "Template function references data stream \"" name "\", which does not exist in the package")
    }
  }

  if (placeholders > 0)
    report("MINOR", 0, placeholders " \"INFORMATION NOT AVAILABLE\" placeholder(s) left for a human to fill in")

  printf "Summary: %s critical=%d major=%d minor=%d\n", ENVIRON["V_DOC"], count["CRITICAL"], count["MAJOR"], count["MINOR"]
  exit (count["CRITICAL"] + count["MAJOR"] > 0) ? 1 : 0
}
' "$doc"
