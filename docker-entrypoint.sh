#!/bin/sh
set -eu

INPUT_PATH=/data/file.md
OUTPUT_PATH=/out/file.pdf
TEMP_DIR=$(mktemp -d /tmp/md2pdf.XXXXXX)
BUILD_DIR=$TEMP_DIR/build
TEMP_INPUT=$TEMP_DIR/file.md
TEMP_TEX=$BUILD_DIR/file.tex
TEMP_PDF=$BUILD_DIR/file.pdf
LATEX_ENGINE=/opt/texlive/texdir/bin/default/pdflatex
LATEXMK=/opt/texlive/texdir/bin/default/latexmk
SHOW_PAGE_NUMBERS=1

cleanup() {
  rm -rf "$TEMP_DIR"
}

run_pdflatex() {
  "$LATEX_ENGINE" \
    -interaction=nonstopmode \
    -halt-on-error \
    -output-directory="$BUILD_DIR" \
    "$TEMP_TEX"
}

needs_latexmk() {
  grep -Eq '\\(bibliography|addbibresource|printbibliography|cite\{|autocite\{|parencite\{|textcite\{)' "$TEMP_TEX"
}

needs_second_pdflatex_pass() {
  grep -Eq '\\(tableofcontents|listoffigures|listoftables|ref\{|pageref\{|nameref\{|autoref\{|hyperref\[)' "$TEMP_TEX"
}

trap cleanup EXIT INT TERM

if [ ! -f "$INPUT_PATH" ]; then
  printf 'Missing input file: %s\n' "$INPUT_PATH" >&2
  exit 1
fi

if [ "${NO_PAGE_NUMBERS:-0}" = "1" ]; then
  SHOW_PAGE_NUMBERS=0
fi

mkdir -p "$BUILD_DIR" /out
cp "$INPUT_PATH" "$TEMP_INPUT"
cd "$TEMP_DIR"
export TEXINPUTS="$TEXINPUTS:$(pwd):/app:.:/data"
set -- \
  file.md \
  -o build/file.tex \
  --from=gfm+hard_line_breaks+fenced_divs+tex_math_dollars+yaml_metadata_block \
  --template=eisvogel \
  --syntax-highlighting=/app/vscode-light.theme \
  --include-in-header=/app/header.tex \
  --lua-filter=/app/pdf-fixes.lua \
  --standalone \
  --extract-media=./ \
  --resource-path=".:/data" \
  -V "code-block-font-size=\footnotesize" \
  -V colorlinks=true \
  -V linkcolor=linktextblue \
  -V urlcolor=linktextblue \
  -V citecolor=linktextblue \
  -V filecolor=linktextblue \
  -V listings-no-page-break=true \
  -V disable-header-and-footer=true \
  -V paragraphs=true

if [ "$SHOW_PAGE_NUMBERS" -eq 0 ]; then
  set -- "$@" -V pagestyle=empty
fi

pandoc "$@"

if needs_latexmk; then
  "$LATEXMK" \
    -pdf \
    -pdflatex="$LATEX_ENGINE" \
    -interaction=nonstopmode \
    -halt-on-error \
    -output-directory="$BUILD_DIR" \
    "$TEMP_TEX"
else
  run_pdflatex

  if needs_second_pdflatex_pass; then
    run_pdflatex
  fi
fi

cp "$TEMP_PDF" "$OUTPUT_PATH"
printf 'Built %s\n' "$OUTPUT_PATH"
