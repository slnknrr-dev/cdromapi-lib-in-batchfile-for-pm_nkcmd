# Test helper: builds a small ISO image with the built-in IMAPI2, mounts it and prints the drive letter.
# usage: powershell -File make-iso.ps1 <folder for the image>
param([Parameter(Mandatory)][string]$Dir)
$ErrorActionPreference = 'Stop'
$root = Join-Path $Dir 'isoroot'; $iso = Join-Path $Dir ('test-' + [Guid]::NewGuid().ToString('N').Substring(0, 8) + '.iso')
New-Item -ItemType Directory $root -Force | Out-Null
Set-Content (Join-Path $root 'readme.txt') 'nkcmd cdrom test'
$image = New-Object -ComObject IMAPI2FS.MsftFileSystemImage
$image.FileSystemsToCreate = 3; $image.VolumeName = 'NKTEST'
$image.Root.AddTree($root, $false)
$result = $image.CreateResultImage()
$cp = New-Object CodeDom.Compiler.CompilerParameters; $cp.CompilerOptions = '/unsafe'
if (-not ('NkIsoWriter' -as [type])) {
  Add-Type -CompilerParameters $cp -TypeDefinition @'
public static class NkIsoWriter {
  public unsafe static void Write(string path, object stream, int blockSize, int blocks) {
    int bytes = 0; byte[] buf = new byte[blockSize]; System.IntPtr ptr = (System.IntPtr)(&bytes);
    var input = (System.Runtime.InteropServices.ComTypes.IStream)stream;
    using (var output = System.IO.File.OpenWrite(path)) { while (blocks-- > 0) { input.Read(buf, blockSize, ptr); output.Write(buf, 0, bytes); } }
  }
}
'@
}
[NkIsoWriter]::Write($iso, $result.ImageStream, $result.BlockSize, $result.TotalBlocks)
$letter = (Mount-DiskImage -ImagePath $iso -PassThru | Get-Volume).DriveLetter
[Console]::Out.WriteLine($letter)
