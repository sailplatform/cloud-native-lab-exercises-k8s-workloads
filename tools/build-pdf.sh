#!/usr/bin/env bash
# ============================================================================
#  build-pdf.sh — build the lab PDF(s) from the markdown files.
# ============================================================================
#  Layout:  Introduction → Part 1 Problems → Part 2 Solutions → Part 3 Practice.
#  Every solution starts on a new page and comes after ALL problems, so the
#  answer is never on the same page as the question.
#
#  Needs: pandoc, and either xelatex (TeX Live) or tectonic.
#  Usage: tools/build-pdf.sh            (run from anywhere in the repo)
#  Area labels: put a one-line `.label` file in an area folder (e.g. "VM") to
#  name its questions "VM Q1"; otherwise the folder name is used.
# ============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

LAB_TITLE="${LAB_TITLE:-Running Workloads on Kubernetes}"
LAB_SUBTITLE="${LAB_SUBTITLE:-Orchestrating Workloads on Kubernetes, Lab 2 of 5}"
OUT="${OUT:-k8s-workloads-lab.pdf}"
CHEATSHEET_OUT="${CHEATSHEET_OUT:-k8s-workloads-cheatsheet.pdf}"

if [[ -n "${PDF_ENGINE:-}" ]]; then ENGINE="$PDF_ENGINE"
elif command -v xelatex >/dev/null 2>&1; then ENGINE=xelatex
elif command -v tectonic >/dev/null 2>&1; then ENGINE=tectonic
else echo "Need xelatex or tectonic to build the PDF." >&2; exit 1
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
BOOK="$WORK/lab.md"

# area label: .label file, else "Virtual Machines" from "1-virtual-machines"
area_label() {
  local area="$1"
  if [[ -f "$area/.label" ]]; then head -n1 "$area/.label"; return; fi
  basename "$area" | sed -E 's/^[0-9]+-//; s/-/ /g' | awk '{for(i=1;i<=NF;i++) $i=toupper(substr($i,1,1)) substr($i,2)} 1'
}

# Print a markdown file without its first H1, with image paths made absolute
# and links to sibling files turned into plain text (they don't work in a PDF).
body() {
  local file="$1" dir
  dir="$(cd "$(dirname "$file")" && pwd)"
  awk 'BEGIN{h=0} /^# / && h==0 {h=1; next} {print}' "$file" \
    | sed -E "s#\]\((\./)?src/#](${dir}/src/#g" \
    | sed -E 's#\[`?([^]`]+)`?\]\((problem|solution)\.md\)#`\1`#g'
}

# Question title from "# Question 3 — Resize a VM"  ->  "Resize a VM"
title_of() {
  head -n 20 "$1" | grep -m1 '^# ' | sed -E 's/^# +//; s/^(Solution +— +)?Question +[0-9]+ *(—|:|-) *//'
}

AREAS=()
while IFS= read -r a; do AREAS+=("$a"); done < <(find . -maxdepth 1 -type d -name '[0-9]*-*' | sort -V)

{
  echo "# Introduction"
  echo
  body README.md | sed -E 's/^(#{2,5}) /#\1 /'
  echo
  echo '\newpage'
  echo
  echo "# Part 1 — Problems"
  echo
  echo "Try each problem first. The solutions are in Part 2."
  for area in "${AREAS[@]}"; do
    label="$(area_label "$area")"
    while IFS= read -r q; do
      n="$(basename "$q" | sed -E 's/^Question-([0-9]+)-.*/\1/')"
      echo; echo '\newpage'; echo
      echo "## ${label} Q${n} — $(title_of "$q/problem.md")"
      echo
      body "$q/problem.md" | sed -E 's/^(#{2,5}) /#\1 /'
    done < <(find "$area" -maxdepth 1 -type d -name 'Question-*' | sort -V)
  done
  echo; echo '\newpage'; echo
  echo "# Part 2 — Solutions"
  echo
  echo "Read a solution only after you tried the problem. Then close it and solve the problem again on your own."
  for area in "${AREAS[@]}"; do
    label="$(area_label "$area")"
    while IFS= read -r q; do
      n="$(basename "$q" | sed -E 's/^Question-([0-9]+)-.*/\1/')"
      echo; echo '\newpage'; echo
      echo "## Solution: ${label} Q${n} — $(title_of "$q/problem.md")"
      echo
      body "$q/solution.md" | sed -E 's/^(#{2,5}) /#\1 /'
    done < <(find "$area" -maxdepth 1 -type d -name 'Question-*' | sort -V)
  done
  echo; echo '\newpage'; echo
  echo "# Part 3 — Practice Exercises"
  for area in "${AREAS[@]}"; do
    if [[ -f "$area/practice/exercises.md" ]]; then
      echo; echo '\newpage'; echo
      echo "## Practice — $(area_label "$area")"
      echo
      body "$area/practice/exercises.md" | sed -E 's/^(#{2,5}) /#\1 /'
    fi
  done
} > "$BOOK"

PANDOC_OPTS=(
  --from markdown-yaml_metadata_block+pipe_tables
  --pdf-engine="$ENGINE"
  --include-in-header="$ROOT/tools/pdf-header.tex"
  -V geometry:margin=2.2cm -V fontsize=10pt -V documentclass=article
  -V colorlinks=true -V linkcolor=blue -V urlcolor=blue
)

pandoc "$BOOK" "${PANDOC_OPTS[@]}" --toc --toc-depth=2 \
  --metadata title="$LAB_TITLE" --metadata subtitle="$LAB_SUBTITLE" \
  --metadata date="$(date +'%B %Y')" \
  -o "$ROOT/$OUT"
echo "Built $OUT"

if [[ -f cheatsheet.md ]]; then
  pandoc cheatsheet.md "${PANDOC_OPTS[@]}" -o "$ROOT/$CHEATSHEET_OUT"
  echo "Built $CHEATSHEET_OUT"
else
  echo "ERROR: cheatsheet.md is missing. Every lab needs a cheat sheet." >&2
  exit 1
fi
