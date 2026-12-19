$ErrorActionPreference='Stop'
$id='Nova_'+[guid]::NewGuid().ToString('N').Substring(0,10)
$dir=Join-Path $env:LOCALAPPDATA "EF30627\$id"
New-Item -ItemType Directory -Path $dir | Out-Null
$c=[System.Data.SqlClient.SqlConnection]::new('Server=(localdb)\EF30627;Integrated Security=true;Database=master;Pooling=false')
$c.Open()
$report=Join-Path $PSScriptRoot "evidencias/$id.txt"
function RegistrarResultado($linea){$linea | Tee-Object -FilePath $report -Append}
try {
 RegistrarResultado "SQL Server LocalDB $($c.ServerVersion) | $id | $([DateTime]::UtcNow.ToString('u'))"
 foreach($file in Get-ChildItem "$PSScriptRoot/sql/*.sql" | Sort-Object Name){
  RegistrarResultado "=== $($file.Name) ==="
  $sql=(Get-Content $file.FullName -Raw -Encoding UTF8).Replace('LABNOVA',$id).Replace('CARPETA',$dir.Replace("'","''"))
  foreach($batch in $sql -split '(?im)^GO\s*$'){
   if(!$batch.Trim()){continue}
   $cmd=$c.CreateCommand();$cmd.CommandText=$batch;$cmd.CommandTimeout=120
   $r=$cmd.ExecuteReader()
   try {do {
    if($r.FieldCount -gt 0){
     RegistrarResultado ($(for($i=0;$i -lt $r.FieldCount;$i++){$r.GetName($i)}) -join ' | ')
     while($r.Read()){RegistrarResultado ($(for($i=0;$i -lt $r.FieldCount;$i++){[string]$r.GetValue($i)}) -join ' | ')}
    }
   }while($r.NextResult())}finally{$r.Close()}
  }
 }
 Get-ChildItem $dir -File | Where-Object Extension -In '.bak','.trn' | ForEach-Object {RegistrarResultado "$($_.Name) | $($_.Length) bytes"}
 RegistrarResultado 'FIN | Todas las comprobaciones superadas'
 Write-Host "Archivos locales: $dir"
} finally {$c.Close()}
