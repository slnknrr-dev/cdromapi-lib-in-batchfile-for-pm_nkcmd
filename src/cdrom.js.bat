@if (@X)==(@Y) @end /* cdrom: CD/DVD drives. nkcmd package, JScript build, ABI 1..1
@rem nkcmd-features: list state eject
@if not defined NKCMD_VER (@echo cdrom - part of nkcmd. Install it with: nkcmd pm add cdrom.nkpkg>&2&@echo.>&2&@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" cdrom --help 1>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".cdrom.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.cdrom.bad%" == "0" (@set ".cdrom.bad="&@echo cdrom: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".cdrom.bad="
@rem nkcmd puts a .js copy next to this file: cscript starts .js faster than .bat
@if exist "%~dpn0.js" (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~dpn0.js" %*) else (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" %*)
@goto :eof
*/
var A = WScript.Arguments, fso = new ActiveXObject("Scripting.FileSystemObject");
var BIT = {LOADED: 1, EMPTY: 2, OPEN: 4, DISABLED: 8, NOTCDROM: 16};
var VERBS = {state: 1, eject: 1, close: 1, enable: 1, disable: 1};
function say(s) { try { WScript.StdOut.WriteLine(s); } catch (e) { s = String(s); for (var j = 0; j < s.length; j++) { try { WScript.StdOut.Write(s.charAt(j)); } catch (x) { WScript.StdOut.Write("?"); } } WScript.StdOut.WriteLine(""); } }
function warn(s) { WScript.StdErr.WriteLine("cdrom: " + s); }
function help() {
  say("cdrom - CD/DVD drives");
  say("  cdrom                         list drives, one D:\\ per line; errorlevel = count");
  say("  cdrom <drive...>              only those of the given drives that are CD/DVD; errorlevel = count");
  say("  cdrom [drive...] state        D:\\ LOADED|EMPTY|DISABLED|NOTCDROM; errorlevel = bit mask");
  say("                                LOADED=1 EMPTY=2 OPEN=4 DISABLED=8 NOTCDROM=16");
  say("  cdrom [drive...] eject        D:\\ OK|FAIL EJECT [REASON]; errorlevel = failures");
  say("  cdrom [drive...] close|disable|enable   in the PowerShell build (nkcmd passes them on)");
  say("  drive: d  d:  d:\\  D:\\    no drive = every CD/DVD drive");
  say("  api: nkcmd .cdrom.list [drive...]   nkcmd .cdrom.state [drive...]");
  say("  this build reports a drive with an open tray as EMPTY");
}
function norm(s) { var m = /^([A-Za-z])(:\\?)?$/.exec(s); return m ? m[1].toUpperCase() + ":" : null; }
function isCd(d) { return fso.DriveExists(d) && fso.GetDrive(d).DriveType == 4; }
function cdroms() {
  var r = [], e = new Enumerator(fso.Drives);
  for (; !e.atEnd(); e.moveNext()) if (e.item().DriveType == 4) r.push(e.item().DriveLetter + ":");
  return r;
}
function remembered(d) {
  try { return new ActiveXObject("WScript.Shell").RegRead("HKCU\\Software\\nkcmd\\cdrom\\" + d); } catch (x) { return null; }
}
function state(d) {
  if (isCd(d)) return fso.GetDrive(d).IsReady ? "LOADED" : "EMPTY";
  if (!fso.DriveExists(d) && remembered(d)) return "DISABLED";
  return "NOTCDROM";
}
function eject(d) {
  var item = new ActiveXObject("Shell.Application").NameSpace(17).ParseName(d + "\\");
  if (!item) return "NO_SHELL_ITEM";
  item.InvokeVerb("Eject");
  // the verb works asynchronously: stay alive until the media is gone (a tray: not ready; an ISO: no drive)
  for (var t = 0; t < 25; t++) { if (!fso.DriveExists(d) || !fso.GetDrive(d).IsReady) return ""; WScript.Sleep(200); }
  return "TIMEOUT";
}

var a = [], cmd = A.length ? A(0) : "cdrom", verb = null, drives = [], seen = {};
for (var i = 1; i < A.length; i++) a.push(A(i));
if (a.length && (a[0] == "--help" || a[0] == "-h" || a[0] == "/?" || a[0] == "-?")) { help(); WScript.Quit(0); }
if (cmd.charAt(0) == ".") {
  if (cmd.toLowerCase() == ".cdrom.list") verb = null;
  else if (cmd.toLowerCase() == ".cdrom.state") verb = "state";
  else { warn("unknown method " + cmd); WScript.Quit(-1); }
} else if (a.length && VERBS[a[a.length - 1].toLowerCase()]) {
  verb = a.pop().toLowerCase();
}
for (var i = 0; i < a.length; i++) {
  var d = norm(a[i]);
  if (!d) { warn("not a drive: " + a[i] + " (see: nkcmd cdrom --help)"); WScript.Quit(-1); }
  if (!seen[d]) { seen[d] = 1; drives.push(d); }
}

if (verb == null) {
  var n = 0, list = drives.length ? drives : cdroms();
  for (var i = 0; i < list.length; i++) if (isCd(list[i])) { say(list[i] + "\\"); n++; }
  WScript.Quit(n);
}
// not in this build: -9 makes nkcmd pass the call to the next build (PowerShell)
if (verb == "close" || verb == "enable" || verb == "disable") WScript.Quit(-9);
var list = drives.length ? drives : cdroms();
if (verb == "state") {
  var mask = 0;
  for (var i = 0; i < list.length; i++) { var s = state(list[i]); say(list[i] + "\\ " + s); mask |= BIT[s]; }
  WScript.Quit(mask);
}
var fails = 0, V = verb.toUpperCase();
for (var i = 0; i < list.length; i++) {
  var d = list[i], why = "";
  if (!isCd(d)) why = "NOTCDROM";
  else if (verb == "close") why = "NOT_SUPPORTED";
  else { try { why = eject(d); } catch (x) { why = "ERROR"; } }
  if (why) { say(d + "\\ FAIL " + V + " " + why); fails++; } else say(d + "\\ OK " + V);
}
WScript.Quit(fails);
