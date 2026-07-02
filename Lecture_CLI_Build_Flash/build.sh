#!/usr/bin/env bash
# ============================================================
#  build.sh  -  Bien dich slide Beamer (main.tex) ra main.pdf
#  ------------------------------------------------------------
#  Dung XeLaTeX, CHAY 2 LAN de cap nhat muc luc & thanh nav.
#  Chay duoc tren may moi: co the tu cai LaTeX + font neu thieu.
#
#  Cach dung:
#     ./build.sh              # build binh thuong
#     ./build.sh --install    # cai TeX Live + font (may moi) roi build
#     ./build.sh --clean      # build xong don file phu (.aux, .log...)
#  (Co the ket hop:  ./build.sh --install --clean)
# ============================================================
set -euo pipefail

MAIN="main"
cd "$(dirname "$0")"      # luon lam viec trong thu muc chua script

DO_INSTALL=0
DO_CLEAN=0
for arg in "$@"; do
  case "$arg" in
    --install) DO_INSTALL=1 ;;
    --clean)   DO_CLEAN=1 ;;
    *) echo ">> Bo qua tham so la: $arg" ;;
  esac
done

install_latex() {
  echo ">> Dang cai TeX Live (XeLaTeX) + font, can quyen sudo..."
  if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y \
      texlive-xetex texlive-latex-extra texlive-fonts-recommended \
      texlive-lang-other fonts-inter fonts-cascadia-code
  elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y texlive-xetex texlive-collection-latexextra \
      texlive-collection-fontsrecommended
  elif command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --needed --noconfirm texlive-xetex texlive-latexextra \
      texlive-fontsrecommended
  elif command -v brew >/dev/null 2>&1; then
    brew install --cask mactex-no-gui
  else
    echo "!! Khong nhan dien duoc trinh quan ly goi. Hay cai TeX Live thu cong." >&2
    exit 1
  fi
}

[[ $DO_INSTALL -eq 1 ]] && install_latex

if ! command -v xelatex >/dev/null 2>&1; then
  echo "!! Khong tim thay 'xelatex'." >&2
  echo "   Chay lai voi:  ./build.sh --install   de tu cai LaTeX." >&2
  exit 1
fi

echo ">> Bien dich lan 1/2..."
xelatex -interaction=nonstopmode -halt-on-error "$MAIN.tex"
echo ">> Bien dich lan 2/2 (cap nhat muc luc/nav)..."
xelatex -interaction=nonstopmode -halt-on-error "$MAIN.tex"

if [[ $DO_CLEAN -eq 1 ]]; then
  echo ">> Don file phu..."
  rm -f "$MAIN".aux "$MAIN".log "$MAIN".nav "$MAIN".out \
        "$MAIN".snm "$MAIN".toc "$MAIN".vrb missfont.log
fi

echo ">> XONG: $(pwd)/$MAIN.pdf"
