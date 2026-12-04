@rem cdrom tests through nkcmd. Usage: tests\test-cdrom.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA. Drive C: is assumed to be a fixed disk.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile\main\nkcmd.cmd"
@set "T=%TEMP%\cdrom-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\cdrom.nkpkg" >NUL
@call :rc 0 "pm add"

@call "%N%" cdrom >"%T%\o.txt"
@set "RC=%ERRORLEVEL%"
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "LINES=%%C"
@if "%RC%" == "%LINES%" (@call :ok "cdrom: errorlevel = number of lines (%LINES%)") else (@call :fail "cdrom: errorlevel %RC%, lines %LINES%")
@call "%N%" cdrom c: >"%T%\o.txt"
@call :rc 0 "cdrom c: (fixed disk) counts 0"
@call :lines 0 "cdrom c: prints nothing"
@call "%N%" cdrom c state >"%T%\o.txt"
@call :rc 16 "cdrom c state: NOTCDROM bit"
@call :first "C:\ NOTCDROM" "cdrom c state: line"
@call "%N%" .cdrom.state C:\ >"%T%\o.txt"
@call :first "C:\ NOTCDROM" "api .cdrom.state"
@call "%N%" cdrom c: eject >"%T%\o.txt"
@call :rc 1 "eject of a fixed disk: 1 failure"
@call :first "C:\ FAIL EJECT NOTCDROM" "eject of a fixed disk: line"
@call "%N%" cdrom c: d: c: STATE >"%T%\o.txt"
@call :lines 2 "repeated drives are reported once; verb is case-insensitive"
@call "%N%" cdrom c: disable >NUL 2>NUL
@call :rc -5 "disable: not in the JScript build"
@call "%N%" cdrom xyz >NUL 2>NUL
@call :rc -1 "bad drive argument: -1"
@call "%N%" cdrom --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "cdrom - CD/DVD drives (JScript build)" "--help: first line"

@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@"%WinDir%\System32\cmd.exe" /D /C exit /b %FAILS%
@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - %~1
@goto :eof
