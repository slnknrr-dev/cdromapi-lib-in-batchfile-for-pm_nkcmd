@rem Builds dist\cdrom.nkpkg with "nkcmd pm pack". The version comes from the table in README.md.
@rem NKCMD = path to nkcmd.cmd; default: the nkcmd repository next to this one.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\nkcmd-cli-in-batchfile\main\nkcmd.cmd"
@if not exist "%NK%" (@echo build: nkcmd.cmd not found, set NKCMD>&2&@endlocal&@exit /b 1)
@set "VER="
@for /f "tokens=2 delims=| " %%V in ('@"%WinDir%\System32\findstr.exe" /b /c:"| version |" "%~dp0README.md"') do @set "VER=%%V"
@if not defined VER (@echo build: no "| version |" row in README.md>&2&@endlocal&@exit /b 1)
@if not exist "%~dp0dist\" @mkdir "%~dp0dist"
@call "%NK%" pm pack "%~dp0src\cdrom.js.bat" cdrom %VER% js >"%~dp0dist\cdrom.nkpkg"
@if errorlevel 1 (@echo build: pack failed>&2&@endlocal&@exit /b 1)
@echo dist\cdrom.nkpkg cdrom@%VER%+js
@endlocal&@exit /b 0
