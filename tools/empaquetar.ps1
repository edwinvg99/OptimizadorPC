# Genera dist\OptimizadorPC.zip con lo necesario para usar la app (para subir a GitHub Releases).
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot
$dist = Join-Path $raiz 'dist'
$tmp = Join-Path $dist 'OptimizadorPC'
if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
New-Item -ItemType Directory "$tmp\src" -Force | Out-Null
Copy-Item "$raiz\src\*.ps1" "$tmp\src\"
Copy-Item "$raiz\Abrir Optimizador.bat", "$raiz\config.json", "$raiz\LICENSE", "$raiz\README.md" $tmp
Compress-Archive -Path $tmp -DestinationPath (Join-Path $dist 'OptimizadorPC.zip')
Remove-Item $tmp -Recurse -Force
$zip = Get-Item (Join-Path $dist 'OptimizadorPC.zip')
"Listo: {0} ({1:N0} KB)" -f $zip.FullName, ($zip.Length / 1KB)
