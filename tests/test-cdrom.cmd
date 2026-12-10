@rem cdrom tests through nkcmd. Usage: tests\test-cdrom.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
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
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (js ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" cdrom --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "cdrom - CD/DVD drives" "--help: first line"
@call "%N%" cdrom --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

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
@call "%N%" cdrom c: close >"%T%\o.txt"
@call :first "C:\ FAIL CLOSE NOTCDROM" "close of a fixed disk"
@call "%N%" cdrom c: disable >"%T%\o.txt"
@call :rc 1 "disable of a fixed disk: 1 failure"
@call :first "C:\ FAIL DISABLE NOTCDROM" "disable of a fixed disk: line"
@call "%N%" cdrom c: d: c: STATE >"%T%\o.txt"
@call :lines 2 "repeated drives are reported once; verb is case-insensitive"
@call "%N%" cdrom xyz >NUL 2>NUL
@call :rc -1 "bad drive argument: -1"
@if not "%NKTEST_ISO%" == "1" (@echo # ISO checks skipped: set NKTEST_ISO=1&@goto cdrom.iso.done)
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0make-iso.ps1" "%T%" >"%T%\letter.txt" 2>NUL
@set "X="
@set /p X=<"%T%\letter.txt"
@if not defined X (@call :fail "ISO: mounted"&@goto cdrom.iso.done)
@"%WinDir%\System32\ping.exe" -n 2 127.0.0.1 >NUL
@call "%N%" cdrom %X%: state >"%T%\o.txt"
@call :rc 1 "ISO: LOADED"
@call "%N%" cdrom %X%: eject >"%T%\o.txt"
@call :first "%X%:\ OK EJECT" "ISO: eject unmounts it"
@rem the shell verb unmounts asynchronously: wait up to 10 seconds
@for /l %%W in (1,1,10) do @(@if exist %X%:\ @"%WinDir%\System32\ping.exe" -n 2 127.0.0.1 >NUL)
@call "%N%" cdrom %X%: >"%T%\o.txt"
@call :rc 0 "ISO: the drive is gone"
:cdrom.iso.done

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

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
