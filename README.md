# cdrom: CD/DVD drives for nkcmd

| field | value |
|---|---|
| kind | package |
| name | cdrom |
| version | 0.1.0 |
| category | hardware |
| builds | js |
| abi | 1 |

A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile), the command set for Windows in one batch file. It lists CD/DVD drives, reports their state and ejects them. It does nothing on its own: run it through `nkcmd`.

## Install

```bat
nkcmd pm add cdrom
```

From a local file instead of the index: `nkcmd pm add cdrom.nkpkg` (built by `build.cmd`, see below, or downloaded from the releases).

## Use

```
nkcmd cdrom                         list drives, one D:\ per line; errorlevel = count
nkcmd cdrom <drive...>              only those of the given drives that are CD/DVD; errorlevel = count
nkcmd cdrom [drive...] state        D:\ LOADED|EMPTY|DISABLED|NOTCDROM; errorlevel = bit mask
nkcmd cdrom [drive...] eject        D:\ OK|FAIL EJECT [REASON]; errorlevel = failures
```

A drive is written as `d`, `d:`, `d:\` or `D:\`; the output always uses `D:\`. Without drives, every CD/DVD drive is used.

| errorlevel | meaning |
|---|---|
| list, filter | number of lines printed: `nkcmd cdrom d:` gives 1 if `D:` is a CD/DVD drive, else 0 |
| `state` | bit mask of all printed states: LOADED=1, EMPTY=2, OPEN=4, DISABLED=8, NOTCDROM=16 |
| `eject`, `close` | number of failed drives; 0 = all done |
| below zero | an error of nkcmd or of the call: -1 bad arguments, -5 not in this build |

From another batch file, call it with `call`:

```bat
call nkcmd cdrom d:
if errorlevel 1 echo D: is a CD/DVD drive

for /f "tokens=1,2" %%a in ('nkcmd cdrom state') do echo %%a is %%b
```

`for /f` does not pass on the errorlevel; read it from a direct `call`.

## Limits of the JScript build

- A drive with an open tray is reported as `EMPTY`: Windows scripting does not tell an open tray from an empty one.
- `close`, `enable` and `disable` need a PowerShell build that is not written yet: `close` reports `FAIL CLOSE NOT_SUPPORTED`, `enable` and `disable` exit with -5.
- A mounted ISO image is a CD/DVD drive for Windows, and `eject` unmounts it.

## Build and test

```bat
build.cmd                 :: dist\cdrom.nkpkg, version from the table above
tests\test-cdrom.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `cdrom.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
