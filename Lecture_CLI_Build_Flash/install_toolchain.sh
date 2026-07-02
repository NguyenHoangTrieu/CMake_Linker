#!/usr/bin/env bash
# ============================================================
#  install_toolchain.sh  -  Cai bo cong cu Build & Flash STM32
#  ------------------------------------------------------------
#  Cai: arm-none-eabi-gcc, CMake, Ninja (+ Java/unzip cho bo cai)
#       va chuan bi STM32CubeProgrammer (PATH + udev rules).
#  Ho tro Ubuntu/Debian (apt). Chay duoc tren may moi mua ve.
#
#  Cach dung:
#     ./install_toolchain.sh
#         -> cai 3 cong cu; huong dan tai CubeProgrammer neu chua co.
#
#     ./install_toolchain.sh  ~/Downloads/en.stm32cubeprg-lin-*.zip
#         -> neu da TAI SAN file .zip CubeProgrammer, script tu giai
#            nen & chay bo cai (giao dien Java), roi cau hinh PATH+udev.
# ============================================================
set -euo pipefail

echo "=== [1/4] Cap nhat apt & cai 3 cong cu bien dich ==="
sudo apt-get update
sudo apt-get install -y gcc-arm-none-eabi cmake ninja-build default-jre unzip

echo "=== [2/4] STM32CubeProgrammer ==="
PRG_HOME="$HOME/STMicroelectronics/STM32Cube/STM32CubeProgrammer"
PRG_BIN="$PRG_HOME/bin"

if command -v STM32_Programmer_CLI >/dev/null 2>&1 || [[ -x "$PRG_BIN/STM32_Programmer_CLI" ]]; then
  echo ">> Da co CubeProgrammer, bo qua buoc cai."
elif [[ $# -ge 1 && -f "${1:-}" ]]; then
  ZIP="$1"
  echo ">> Giai nen $ZIP va chay bo cai (giao dien Java, bam Next...)..."
  TMPD="$(mktemp -d)"
  unzip -o "$ZIP" -d "$TMPD"
  SETUP="$(find "$TMPD" -name 'SetupSTM32CubeProgrammer*' | head -n1)"
  if [[ -n "$SETUP" ]]; then
    chmod +x "$SETUP"
    "$SETUP"
  else
    echo "!! Khong tim thay file Setup trong zip. Kiem tra lai file tai ve." >&2
  fi
else
  cat <<'EOF'
>> CHUA co CubeProgrammer va ban chua dua file .zip vao.
   CubeProgrammer CAN dang nhap tai khoan ST (mien phi) nen KHONG the
   tai tu dong duoc. Hay:
     1. Vao trang chu ST, tim "STM32CubeProgrammer", tai ban Linux (.zip).
     2. Chay lai script kem duong dan file zip, vi du:
          ./install_toolchain.sh ~/Downloads/en.stm32cubeprg-lin-*.zip
EOF
fi

echo "=== [3/4] Cau hinh PATH + udev rules ==="
if [[ -d "$PRG_BIN" ]]; then
  if ! grep -q "STM32_PRG_PATH" "$HOME/.bashrc" 2>/dev/null; then
    {
      echo ""
      echo "# STM32CubeProgrammer (them boi install_toolchain.sh)"
      echo "export STM32_PRG_PATH=\"$PRG_BIN\""
      echo 'export PATH="$STM32_PRG_PATH:$PATH"'
    } >> "$HOME/.bashrc"
    echo ">> Da them PATH vao ~/.bashrc (mo terminal moi hoac chay: source ~/.bashrc)."
  else
    echo ">> PATH da co san trong ~/.bashrc, bo qua."
  fi

  RULES_DIR="$PRG_HOME/Drivers/rules"
  if [[ -d "$RULES_DIR" ]]; then
    sudo cp "$RULES_DIR/"*.rules /etc/udev/rules.d/
    sudo udevadm control --reload-rules && sudo udevadm trigger
    echo ">> Da cai udev rules. RUT & CAM LAI ST-Link de quyen moi co hieu luc."
  fi
else
  echo ">> Chua thay thu muc CubeProgrammer -> bo qua PATH/udev (lam lai sau khi cai)."
fi

echo "=== [4/4] Kiem tra ==="
export PATH="$PRG_BIN:$PATH"
for c in arm-none-eabi-gcc cmake ninja STM32_Programmer_CLI; do
  if command -v "$c" >/dev/null 2>&1; then
    printf "  [ OK ]  %s\n" "$c"
  else
    printf "  [ -- ]  %s  (chua co)\n" "$c"
  fi
done
echo ""
echo "Hoan tat. Neu STM32_Programmer_CLI con [ -- ]: hoan tat cai CubeProgrammer,"
echo "roi mo terminal MOI (hoac 'source ~/.bashrc') va kiem tra lai."
