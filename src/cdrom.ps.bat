@rem cdrom: CD/DVD drives. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: list state eject close enable disable
@if not defined NKCMD_VER (@echo cdrom - part of nkcmd. Install it with: nkcmd pm add cdrom, then: nkcmd cdrom --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".cdrom.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.cdrom.bad%" == "0" (@set ".cdrom.bad="&@echo cdrom: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".cdrom.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'cdrom'
# PowerShell 2.0 compatible. Exit codes with "exit N" (also from functions); [Environment]::Exit costs seconds.
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Warn([string]$s) { [Console]::Error.WriteLine("${PKG}: $s") }
function Fail([string]$s) { Warn $s; exit -1 }
function IsHelp([string]$x) { $x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?' }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$CMD = ''; if ($argv.Count) { $CMD = $argv[0] }
$a = @($argv | Select-Object -Skip 1)
# native code is compiled once into %LOCALAPPDATA%\nkcmd.cli\native, named by a hash of its source
function Use-Native([string]$code, [string]$type) {
  if ($type -as [type]) { return }
  $dir = Join-Path $env:LOCALAPPDATA 'nkcmd.cli\native'
  $sha = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($code))).Replace('-', '').Substring(0, 16)
  $dll = Join-Path $dir "$PKG-$sha.dll"
  if (-not (Test-Path $dll)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $tmp = "$dll.$PID.tmp"
    Add-Type -TypeDefinition $code -OutputAssembly $tmp -OutputType Library
    try { Move-Item $tmp $dll -Force } catch { $dll = $tmp }
  }
  if (-not ($type -as [type])) { Add-Type -Path $dll }
}
function Help {
  Say 'cdrom - CD/DVD drives'
  Say '  cdrom                         list drives, one D:\ per line; errorlevel = count'
  Say '  cdrom <drive...>              only those of the given drives that are CD/DVD; errorlevel = count'
  Say '  cdrom [drive...] state        D:\ LOADED|EMPTY|DISABLED|NOTCDROM; errorlevel = bit mask'
  Say '                                LOADED=1 EMPTY=2 OPEN=4 DISABLED=8 NOTCDROM=16'
  Say '  cdrom [drive...] eject|close  D:\ OK|FAIL EJECT|CLOSE [REASON]; errorlevel = failures'
  Say '  cdrom [drive...] disable|enable   turns the device off or on (needs an elevated prompt)'
  Say '  drive: d  d:  d:\  D:\    no drive = every CD/DVD drive (enable: every drive disabled by cdrom)'
  Say '  api: nkcmd .cdrom.list [drive...]   nkcmd .cdrom.state [drive...]'
  Say '  a drive with an open tray is reported as EMPTY'
}
$MEM = 'Software\nkcmd\cdrom'
$BIT = @{ 'LOADED' = 1; 'EMPTY' = 2; 'OPEN' = 4; 'DISABLED' = 8; 'NOTCDROM' = 16 }
function Norm($s) { $m = [regex]::Match($s, '^([A-Za-z])(:\\?)?$'); if ($m.Success) { $m.Groups[1].Value.ToUpper() + ':' } else { $null } }
function DriveOf($d) { @([IO.DriveInfo]::GetDrives() | Where-Object { $_.Name -eq "$d\" })[0] }
function IsCd($d) { $x = DriveOf $d; $x -and [string]$x.DriveType -eq 'CDRom' }
function Cdroms { @([IO.DriveInfo]::GetDrives() | Where-Object { [string]$_.DriveType -eq 'CDRom' } | ForEach-Object { $_.Name.Substring(0, 2) }) }
function Remembered { $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($MEM); if ($k) { @($k.GetValueNames()) } else { @() } }
function RememberedId($d) { $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($MEM); if ($k) { $k.GetValue($d) } else { $null } }
function State($d) {
  $x = DriveOf $d
  if ($x -and [string]$x.DriveType -eq 'CDRom') { if ($x.IsReady) { return 'LOADED' } else { return 'EMPTY' } }
  if (-not $x -and (RememberedId $d)) { return 'DISABLED' }
  return 'NOTCDROM'
}
function Native {
  Use-Native @'
using System; using System.Runtime.InteropServices;
public static class NkCdrom {
  [StructLayout(LayoutKind.Sequential)] public struct DEVINFO { public int cbSize; public Guid ClassGuid; public int DevInst; public IntPtr Reserved; }
  [StructLayout(LayoutKind.Sequential)] public struct PROPCHANGE { public int cbSize; public int InstallFunction; public int StateChange; public int Scope; public int HwProfile; }
  [DllImport("setupapi.dll", SetLastError = true)] static extern IntPtr SetupDiCreateDeviceInfoList(IntPtr classGuid, IntPtr parent);
  [DllImport("setupapi.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool SetupDiOpenDeviceInfo(IntPtr set, string id, IntPtr parent, int flags, ref DEVINFO data);
  [DllImport("setupapi.dll", SetLastError = true)] static extern bool SetupDiSetClassInstallParams(IntPtr set, ref DEVINFO data, ref PROPCHANGE p, int size);
  [DllImport("setupapi.dll", SetLastError = true)] static extern bool SetupDiCallClassInstaller(int fn, IntPtr set, ref DEVINFO data);
  [DllImport("setupapi.dll")] static extern bool SetupDiDestroyDeviceInfoList(IntPtr set);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateFile(string n, uint access, uint share, IntPtr sa, uint disp, uint flags, IntPtr t);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool DeviceIoControl(IntPtr h, uint code, IntPtr i, uint il, IntPtr o, uint ol, out uint ret, IntPtr ov);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
  // 0 or a Win32 error code
  public static int SetEnabled(string id, bool on) {
    IntPtr set = SetupDiCreateDeviceInfoList(IntPtr.Zero, IntPtr.Zero);
    if (set == new IntPtr(-1)) return Marshal.GetLastWin32Error();
    try {
      DEVINFO d = new DEVINFO(); d.cbSize = Marshal.SizeOf(d);
      if (!SetupDiOpenDeviceInfo(set, id, IntPtr.Zero, 0, ref d)) return Marshal.GetLastWin32Error();
      PROPCHANGE p = new PROPCHANGE(); p.cbSize = 8; p.InstallFunction = 0x12; p.StateChange = on ? 1 : 2; p.Scope = 1;
      if (!SetupDiSetClassInstallParams(set, ref d, ref p, Marshal.SizeOf(p))) return Marshal.GetLastWin32Error();
      if (!SetupDiCallClassInstaller(0x12, set, ref d)) return Marshal.GetLastWin32Error();
      return 0;
    } finally { SetupDiDestroyDeviceInfoList(set); }
  }
  public static int Ioctl(string drive, uint code) {
    IntPtr h = CreateFile("\\\\.\\" + drive, 0x80000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
    if (h == new IntPtr(-1)) return Marshal.GetLastWin32Error();
    uint r; bool ok = DeviceIoControl(h, code, IntPtr.Zero, 0, IntPtr.Zero, 0, out r, IntPtr.Zero);
    int e = ok ? 0 : Marshal.GetLastWin32Error(); CloseHandle(h); return e;
  }
}
'@ 'NkCdrom'
}
function Reason($e) { if ($e -eq 5) { 'ACCESS_DENIED' } else { 'ERROR_' + ('{0:X}' -f $e) } }
function PnpId($d) { $c = @(Get-WmiObject Win32_CDROMDrive | Where-Object { $_.Drive -eq $d })[0]; if ($c) { $c.PNPDeviceID } else { $null } }

$CMDV = $CMD.ToLower(); $verb = $null; $drives = @()
$rest = @()
foreach ($x in $a) {
  if (IsHelp $x) { Help; exit 0 }
  if ($x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
if ($CMDV.StartsWith('.')) {
  if ($CMDV -eq '.cdrom.list') { $verb = $null } elseif ($CMDV -eq '.cdrom.state') { $verb = 'state' } else { Fail "unknown method $CMD" }
} elseif ($rest.Count -and @('state', 'eject', 'close', 'enable', 'disable') -contains $rest[$rest.Count - 1].ToLower()) {
  $verb = $rest[$rest.Count - 1].ToLower(); $rest = @($rest | Select-Object -First ($rest.Count - 1))
}
foreach ($r in $rest) { $d = Norm $r; if (-not $d) { Fail "not a drive: $r (see: nkcmd cdrom --help)" }; if ($drives -notcontains $d) { $drives += $d } }
if (-not $verb) {
  $n = 0; $list = $drives; if (-not $list.Count) { $list = Cdroms }
  foreach ($d in $list) { if (IsCd $d) { Say "$d\"; $n++ } }
  exit $n
}
$list = $drives
if (-not $list.Count) {
  if ($verb -eq 'enable') { $list = Remembered }
  elseif ($verb -eq 'state') { $list = @(Cdroms) + @(Remembered | Where-Object { -not (DriveOf $_) }) }
  else { $list = Cdroms }
}
if ($verb -eq 'state') {
  $mask = 0
  foreach ($d in $list) { $s = State $d; Say "$d\ $s"; $mask = $mask -bor $BIT[$s] }
  exit $mask
}
$fails = 0; $V = $verb.ToUpper()
foreach ($d in $list) {
  $why = ''
  switch ($verb) {
    'eject' {
      if (-not (IsCd $d)) { $why = 'NOTCDROM' }
      else {
        try { $it = (New-Object -ComObject Shell.Application).NameSpace(17).ParseName("$d\"); if ($it) { $it.InvokeVerb('Eject') } else { $why = 'NO_SHELL_ITEM' } } catch { $why = 'ERROR' }
        # the verb works asynchronously: wait until the media is gone (a tray: not ready; an ISO: no drive)
        if (-not $why) { $why = 'TIMEOUT'; for ($k = 0; $k -lt 25; $k++) { $x = DriveOf $d; if (-not $x -or -not $x.IsReady) { $why = ''; break }; Start-Sleep -Milliseconds 200 } }
      }
    }
    'close' { if (-not (IsCd $d)) { $why = 'NOTCDROM' } else { Native; $e = [NkCdrom]::Ioctl($d, 0x2D480C); if ($e) { $why = Reason $e } } }
    'disable' {
      if (-not (IsCd $d)) { $why = 'NOTCDROM' }
      else {
        $id = PnpId $d
        if (-not $id) { $why = 'NO_DEVICE' }
        else { Native; $e = [NkCdrom]::SetEnabled($id, $false); if ($e) { $why = Reason $e } else { $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($MEM); $k.SetValue($d, $id); $k.Close() } }
      }
    }
    'enable' {
      if (IsCd $d) { }
      else {
        $id = RememberedId $d
        if (-not $id) { $why = 'NOT_DISABLED_BY_CDROM' }
        else { Native; $e = [NkCdrom]::SetEnabled($id, $true); if ($e) { $why = Reason $e } else { $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($MEM); $k.DeleteValue($d, $false); $k.Close() } }
      }
    }
  }
  if ($why) { Say "$d\ FAIL $V $why"; $fails++ } else { Say "$d\ OK $V" }
}
exit $fails
