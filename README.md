# cdrom: CD/DVD drives for nkcmd

| field | value |
|---|---|
| kind | package |
| name | cdrom |
| version | 0.1.0 |
| category | hardware |
| builds | js ps |
| abi | 1 |

Lists CD/DVD drives, reports their state, ejects and closes trays, and turns drives off and on. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile-for-sysadmin), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Builds: JScript, PowerShell. nkcmd runs the faster build first and passes a command it lacks to the other one; `--help` comes from the build with more features (`nkcmd pm ls` shows them). `NKCMD_HOST=js` or `NKCMD_HOST=ps` puts that build first.

## Install

```bat
nkcmd pm add cdrom
```

From a local file instead of the index: `nkcmd pm add cdrom.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd cdrom                          list drives, one D:\ per line; errorlevel = count
nkcmd cdrom <drive...>               only those of the given drives that are CD/DVD; errorlevel = count
nkcmd cdrom [drive...] state         D:\ LOADED|EMPTY|DISABLED|NOTCDROM; errorlevel = bit mask
                                     LOADED=1 EMPTY=2 OPEN=4 DISABLED=8 NOTCDROM=16
nkcmd cdrom [drive...] eject|close   D:\ OK|FAIL EJECT|CLOSE [REASON]; errorlevel = failures
nkcmd cdrom [drive...] disable|enable   turns the device off or on (needs an elevated prompt)

drive: d  d:  d:\  D:\    no drive = every CD/DVD drive (enable: every drive disabled by cdrom)
```

```bat
call nkcmd cdrom d:
if errorlevel 1 echo D: is a CD/DVD drive
for /f "tokens=1,2" %%a in ('nkcmd cdrom state') do echo %%a is %%b
```

Two builds: the JScript build lists, reports the state and ejects; the PowerShell build also closes trays (`IOCTL_STORAGE_LOAD_MEDIA`) and disables and enables the device (SetupAPI), so nkcmd prefers it. A disabled drive loses its letter: `disable` remembers the device under `HKCU\Software\nkcmd\cdrom`, `state` reports it as `DISABLED`, and `enable` turns it back on by that record. A drive with an open tray is reported as `EMPTY`: telling an open tray from an empty one needs SCSI commands that require administrator rights. A mounted ISO image is a CD/DVD drive for Windows, and `eject` unmounts it.

The checks with a mounted ISO image run only with `NKTEST_ISO=1`.

From another batch file, call it with `call nkcmd cdrom ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this Windows.

## Build and test

```bat
build.cmd                 :: dist\cdrom.nkpkg from every src\cdrom.<host>.bat; version from the table above
tests\test-cdrom.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `cdrom.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
