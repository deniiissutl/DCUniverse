@echo off
chcp 65001 >nul
title DC Universe - Servidor local
cd /d "%~dp0"
echo.
echo  ===========================================================
echo   DC UNIVERSE - servidor local en http://localhost:8080
echo   Deja esta ventana abierta mientras juegas.
echo   Para cerrarlo, cierra la ventana o pulsa Ctrl+C.
echo  ===========================================================
echo.
set "PY="
where py >nul 2>nul && set "PY=py -3"
if not defined PY where python >nul 2>nul && set "PY=python"
if not defined PY (
  echo  No se ha encontrado Python. Instalalo desde https://www.python.org/downloads/
  echo  ^(marca "Add python.exe to PATH"^) y vuelve a abrir este archivo.
  pause
  exit /b 1
)
start "" /min cmd /c "timeout /t 2 /nobreak >nul & start http://localhost:8080/index.html"
%PY% -m http.server 8080 --bind 127.0.0.1
pause
