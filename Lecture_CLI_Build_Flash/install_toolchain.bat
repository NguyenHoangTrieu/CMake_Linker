@echo off
REM ============================================================
REM  install_toolchain.bat  -  Cai bo cong cu Build & Flash STM32
REM  ------------------------------------------------------------
REM  Cai: arm-none-eabi-gcc, CMake, Ninja qua winget + huong dan
REM       cai STM32CubeProgrammer (phai tai tay tu ST).
REM  Danh cho Windows 10/11. Chay tren may moi.
REM  (Chay trong PowerShell/CMD thuong; winget se tu xin quyen.)
REM ============================================================
setlocal EnableExtensions

echo === [1/3] Kiem tra winget ===
where winget >nul 2>nul
if errorlevel 1 (
  echo !! Khong co winget. Mo Microsoft Store, cai/cap nhat "App Installer",
  echo    roi mo cua so MOI va chay lai script nay.
  goto end
)

echo === [2/3] Cai 3 cong cu bien dich ===
winget install --id Arm.GnuArmEmbeddedToolchain -e
winget install --id Kitware.CMake -e
winget install --id Ninja-build.Ninja -e

echo.
echo === [3/3] STM32CubeProgrammer (phai cai thu cong) ===
echo   winget KHONG co CubeProgrammer (can dang nhap tai khoan ST mien phi).
echo     1. Vao trang chu ST, tim "STM32CubeProgrammer", tai ban Windows (.zip).
echo     2. Giai nen, chay SetupSTM32CubeProgrammer-x.x.x.exe
echo        (bam Next... , dong y cai driver ST-Link).
echo     3. Them thu muc bin vao PATH, vi du:
echo        C:\Program Files\STMicroelectronics\STM32Cube\STM32CubeProgrammer\bin
echo        (Nhan Windows -^> go "environment variables" -^> Path -^> New
echo         -^> dan duong dan -^> OK ca 3 cua so)

:end
echo.
echo === Sau khi xong, DONG cua so nay, mo PowerShell MOI va kiem tra: ===
echo     arm-none-eabi-gcc --version
echo     cmake --version
echo     ninja --version
echo     STM32_Programmer_CLI --version
echo.
endlocal
pause
