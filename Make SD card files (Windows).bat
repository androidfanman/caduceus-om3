@echo off
rem Double-click: makes the OM-3 colour editor update file from OM's official OM-3 firmware 1.1.
rem Uses Python if the computer has it. Otherwise downloads Python's official portable build (no installer).
cd /d "%~dp0"
set "PYURL=https://www.python.org/ftp/python/3.12.8/python-3.12.8-embed-amd64.zip"
set "PYSHA=8d3f33be9eb810f23c102f08475af2854e50484b8e4e06275e937be61ce3d2fb"
set "PYDIR=%~dp0python-portable"
set "PYZIP=%TEMP%\om3-python-portable.zip"

where py >nul 2>nul && (py -3 -c "import sys" >nul 2>nul && (py -3 firmware\patch.py %* & goto :done))
if not exist "%PYDIR%\python.exe" (
  echo Downloading Python ^(about 10 MB, one time^)...
  powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $ProgressPreference='SilentlyContinue'; Invoke-WebRequest '%PYURL%' -OutFile '%PYZIP%'; if ((Get-FileHash '%PYZIP%' -Algorithm SHA256).Hash -ne '%PYSHA%') { throw 'the download is damaged (checksum)' }; Expand-Archive '%PYZIP%' -DestinationPath '%PYDIR%' -Force"
  if errorlevel 1 (
    echo.
    echo Stopped: could not get Python. Check the internet connection and try again,
    echo or install Python from python.org and run this file again.
    rmdir /s /q "%PYDIR%" >nul 2>nul
    goto :done
  )
)
"%PYDIR%\python.exe" firmware\patch.py %*

:done
echo.
pause
