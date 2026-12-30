param([string]$Db, [string]$Sql)
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class Lite {
  const string D = "winsqlite3.dll";
  [DllImport(D)] public static extern int sqlite3_open_v2(byte[] f, out IntPtr db, int flags, IntPtr vfs);
  [DllImport(D)] public static extern int sqlite3_prepare_v2(IntPtr db, byte[] sql, int n, out IntPtr st, IntPtr tail);
  [DllImport(D)] public static extern int sqlite3_step(IntPtr st);
  [DllImport(D)] public static extern int sqlite3_column_count(IntPtr st);
  [DllImport(D)] public static extern IntPtr sqlite3_column_text16(IntPtr st, int i);
  [DllImport(D)] public static extern int sqlite3_finalize(IntPtr st);
  [DllImport(D)] public static extern int sqlite3_close(IntPtr db);
}
'@
function Get-Bytes($s) { [Text.Encoding]::UTF8.GetBytes($s + [char]0) }
$h = [IntPtr]::Zero; $st = [IntPtr]::Zero
if ([Lite]::sqlite3_open_v2((Get-Bytes $Db), [ref]$h, 1, [IntPtr]::Zero) -ne 0) { throw "cannot open $Db" }
if ([Lite]::sqlite3_prepare_v2($h, (Get-Bytes $Sql), -1, [ref]$st, [IntPtr]::Zero) -ne 0) { throw "bad query" }
while (($rc = [Lite]::sqlite3_step($st)) -eq 100) {
  $row = for ($i = 0; $i -lt [Lite]::sqlite3_column_count($st); $i++) {
    $p = [Lite]::sqlite3_column_text16($st, $i)
    if ($p -eq [IntPtr]::Zero) { 'NULL' } else { [Runtime.InteropServices.Marshal]::PtrToStringUni($p) }
  }
  $row -join ' | '
}
if ($rc -ne 101) { throw "query failed with code $rc" }
[void][Lite]::sqlite3_finalize($st); [void][Lite]::sqlite3_close($h)
