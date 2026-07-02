@echo off
REM ============================================================
REM  build.bat  -  Bien dich slide Beamer (main.tex) ra main.pdf
REM  ------------------------------------------------------------
REM  Dung XeLaTeX (MiKTeX/TeX Live), CHAY 2 LAN de cap nhat
REM  muc luc & thanh nav.
REM
REM  Cach dung (nhap trong PowerShell/CMD, hoac bam doi vao file):
REM     build.bat              : build binh thuong
REM     build.bat --install    : cai MiKTeX (neu chua co) roi build
REM     build.bat --clean      : build xong don file phu
REM ============================================================
setlocal EnableExtensions
cd /d "%~dp0"
set "MAIN=main"

set "DO_INSTALL=0"
set "DO_CLEAN=0"
:parse
if "%~1"=="" goto after
if /I "%~1"=="--install" set "DO_INSTALL=1"
if /I "%~1"=="--clean"   set "DO_CLEAN=1"
shift
goto parse
:after

if "%DO_INSTALL%"=="1" (
  echo ^>^> Dang cai MiKTeX qua winget...
  winget install --id MiKTeX.MiKTeX -e --silent
  echo ^>^> Neu winget bao loi, cai MiKTeX thu cong tai https://miktex.org
  echo ^>^> Sau khi cai, DONG cua so nay va mo cua so MOI roi chay lai build.bat
)

where xelatex >nul 2>nul
if errorlevel 1 (
  echo !! Khong tim thay xelatex.
  echo    Chay:  build.bat --install    ^(hoac cai MiKTeX/TeX Live thu cong^)
  echo    roi mo cua so MOI va thu lai.
  exit /b 1
)

echo ^>^> Bien dich lan 1/2...
xelatex -interaction=nonstopmode -halt-on-error %MAIN%.tex
if errorlevel 1 goto fail
echo ^>^> Bien dich lan 2/2 (cap nhat muc luc/nav)...
xelatex -interaction=nonstopmode -halt-on-error %MAIN%.tex
if errorlevel 1 goto fail

if "%DO_CLEAN%"=="1" (
  echo ^>^> Don file phu...
  del /q %MAIN%.aux %MAIN%.log %MAIN%.nav %MAIN%.out %MAIN%.snm %MAIN%.toc %MAIN%.vrb missfont.log 2>nul
)

echo ^>^> XONG: %CD%\%MAIN%.pdf
exit /b 0

:fail
echo !! Bien dich LOI. Mo file %MAIN%.log de xem chi tiet.
exit /b 1
