# Motor: leer estado, aplicar y revertir cada optimizacion. Sin interfaz (se puede probar solo).
# Requiere: $script:Tweaks (catalogo.ps1) y $script:RutaEstado

$script:Estado = @{}          # Id -> lista de cambios hechos por la app (respaldo)
$script:Cache = @{}
$script:NicPendiente = $null
$script:LogFn = { param($m, $nivel) Write-Host $m }

function Log($m, $nivel = 'info') { & $script:LogFn $m $nivel }

# ---------------------------------------------------------------- persistencia
function Cargar-Estado {
    $script:Estado = @{}
    if (Test-Path $script:RutaEstado) {
        $o = Get-Content $script:RutaEstado -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($p in $o.PSObject.Properties) { $script:Estado[$p.Name] = @($p.Value | ForEach-Object { $_ }) }
    }
}
function Guardar-Estado {
    $dir = Split-Path $script:RutaEstado
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $o = [ordered]@{}
    foreach ($k in $script:Estado.Keys) { if ($script:Estado[$k].Count) { $o[$k] = @($script:Estado[$k]) } }
    ConvertTo-Json -InputObject $o -Depth 6 | Set-Content $script:RutaEstado -Encoding UTF8
}

# ---------------------------------------------------------------- lectura del sistema (con cache por refresco)
function Limpiar-Cache { $script:Cache = @{} }

function Get-Servicios {
    # Solo los 3 campos que se usan: pedir todos los datos de Win32_Service puede tardar
    # minutos si algun servicio tiene una descripcion lenta de leer (paso en este PC: 90 s vs 0.3 s)
    if (-not $script:Cache.svc) { $script:Cache.svc = @(Get-CimInstance Win32_Service -Property Name, StartMode, State) }
    $script:Cache.svc
}
function Get-NicFisica {
    if (-not $script:Cache.ContainsKey('nic')) {
        $script:Cache.nic = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' |
            Sort-Object { $_.MediaType -ne '802.3' } | Select-Object -First 1
    }
    $script:Cache.nic
}
function Get-PropRed($clave) {
    $nic = Get-NicFisica
    if (-not $nic) { return $null }
    if (-not $script:Cache.nicprops) {
        $script:Cache.nicprops = @(Get-NetAdapterAdvancedProperty -Name $nic.Name -AllProperties -ErrorAction SilentlyContinue)
    }
    # comparacion exacta: '*EEE' no es comodin
    $script:Cache.nicprops | Where-Object { $_.RegistryKeyword -eq $clave } | Select-Object -First 1
}
function Get-EsquemaActivo {
    $t = (powercfg /getactivescheme) -join ' '
    if ($t -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { $Matches[1] }
}
function Get-EnergiaAC($sub, $ajuste) {
    $out = (powercfg /query SCHEME_CURRENT $sub $ajuste 2>$null) -join "`n"
    $m = [regex]::Matches($out, '0x([0-9a-fA-F]{8})')
    if ($m.Count -ge 2) { return [Convert]::ToInt32($m[$m.Count - 2].Groups[1].Value, 16) }
    $null
}
function Get-RegVal($path, $name) {
    if (Test-Path $path) {
        $k = Get-Item -Path $path
        if ($k.GetValueNames() -contains $name) {
            return @{ Existe = $true; Valor = $k.GetValue($name, $null, 'DoNotExpandEnvironmentNames'); Tipo = $k.GetValueKind($name).ToString() }
        }
    }
    @{ Existe = $false }
}
function Fmt($v) { if ($v -is [byte[]] -or $v -is [object[]]) { ($v | ForEach-Object { '{0:X2}' -f [int]$_ }) -join ' ' } else { "$v" } }

# Servicios: por defecto el objetivo es "no Automatico" (Manual). Con Modo='Disabled' el objetivo es Deshabilitado.
function Svc-Cumple($s, $it) { if ($it.Modo -eq 'Disabled') { $s.StartMode -eq 'Disabled' } else { $s.StartMode -ne 'Auto' } }
function Svc-ModoSc($s) {
    switch ($s.StartMode) {
        'Auto' { if ((Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)" -ErrorAction SilentlyContinue).DelayedAutostart -eq 1) { 'delayed-auto' } else { 'auto' } }
        'Manual' { 'demand' }
        'Disabled' { 'disabled' }
        default { 'demand' }
    }
}

# Hipervisor de Windows: opcion de arranque 'hypervisorlaunchtype' (bcdedit). Se aplica al reiniciar.
# Devuelve 'Off', 'Auto', 'ninguno' (sin valor = por defecto) o 'error' (sin permisos de administrador)
function Get-HvConfig {
    $o = (bcdedit /enum '{current}' 2>$null) -join "`n"
    if (-not $o -or $LASTEXITCODE) { return 'error' }
    if ($o -match 'hypervisorlaunchtype\s+(\S+)') { $Matches[1] } else { 'ninguno' }
}
function Set-HvConfig([string]$valor) {
    if ($valor -eq 'ninguno') { bcdedit /deletevalue '{current}' hypervisorlaunchtype | Out-Null }
    else { bcdedit /set '{current}' hypervisorlaunchtype $valor | Out-Null }
    if ($LASTEXITCODE) { throw "bcdedit fallo (codigo $LASTEXITCODE)" }
}
# El cambio guardado todavia no coincide con lo que corre ahora = falta reiniciar
function Test-HvPendiente {
    $cfg = Get-HvConfig
    if ($cfg -eq 'error') { return $false }
    $corriendo = [bool](Get-CimInstance Win32_ComputerSystem -Property HypervisorPresent).HypervisorPresent
    if ($cfg -ieq 'Off') { $corriendo } else { -not $corriendo }
}

function RunPath($h) { "$($h):\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run" }

# ---------------------------------------------------------------- estado de un item: 'si' | 'no' | 'na'
function Test-Item($it) {
    switch ($it.K) {
        'reg' {
            $r = Get-RegVal $it.P $it.N
            if ($r.Existe -and (Fmt $r.Valor) -eq (Fmt $it.V)) { 'si' } else { 'no' }
        }
        'svc' {
            $s = @(Get-Servicios | Where-Object { $_.Name -like $it.N })
            if (-not $s.Count) { 'na' } elseif (@($s | Where-Object { -not (Svc-Cumple $_ $it) }).Count) { 'no' } else { 'si' }
        }
        'pwr' {
            $v = Get-EnergiaAC $it.S $it.A
            if ($null -eq $v) { 'na' } elseif ($v -eq $it.V) { 'si' } else { 'no' }
        }
        'nic' {
            $p = Get-PropRed $it.N
            if (-not $p) { 'na' } elseif ("$($p.RegistryValue)" -eq $it.V) { 'si' } else { 'no' }
        }
        'run' {
            $r = Get-RegVal (RunPath $it.H) $it.N
            if (-not $r.Existe) { 'na' } elseif ($r.Valor[0] -band 1) { 'si' } else { 'no' }
        }
        'hv' {
            $v = Get-HvConfig
            if ($v -eq 'error') { 'na' } elseif ($v -ieq 'Off') { 'si' } else { 'no' }
        }
    }
}

# Resumen de una optimizacion: Estado = activo | inactivo | parcial | na ; ConRespaldo = la app la aplico
function Get-EstadoTweak($t) {
    $res = @($t.Items | ForEach-Object { Test-Item $_ })
    $aplic = @($res | Where-Object { $_ -ne 'na' })
    $estado = if (-not $aplic.Count) { 'na' }
              elseif (@($aplic | Where-Object { $_ -eq 'si' }).Count -eq $aplic.Count) { 'activo' }
              elseif (@($aplic | Where-Object { $_ -eq 'si' }).Count -eq 0) { 'inactivo' }
              else { 'parcial' }
    [pscustomobject]@{ Estado = $estado; ConRespaldo = [bool]($script:Estado[$t.Id].Count) }
}

# ---------------------------------------------------------------- escribir
function Escribir-Reg($path, $name, $value, $type) {
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    if ($type -eq 'Binary') { $value = [byte[]]@($value | ForEach-Object { [byte]$_ }) }
    New-ItemProperty -Path $path -Name $name -Value $value -PropertyType $type -Force | Out-Null
}

function Set-RegConRespaldo($path, $name, $value, $type) {
    $r = Get-RegVal $path $name
    $ant = if ($r.Existe -and $r.Valor -is [byte[]]) { [int[]]$r.Valor } else { $r.Valor }
    Escribir-Reg $path $name $value $type
    [pscustomobject]@{ K = 'reg'; P = $path; N = $name; Existia = $r.Existe; Anterior = $ant; TipoAnterior = $r.Tipo }
}

function Set-NicValor($clave, $valor) {
    $p = Get-PropRed $clave
    $p | Set-NetAdapterAdvancedProperty -RegistryValue $valor -NoRestart
    $script:NicPendiente = $p.Name
}

# Aplica un item. Devuelve los registros de respaldo creados.
function Apply-Item($it) {
    switch ($it.K) {
        'reg' { Set-RegConRespaldo $it.P $it.N $it.V $it.T }
        'svc' {
            foreach ($s in @(Get-Servicios | Where-Object { $_.Name -like $it.N } | Where-Object { -not (Svc-Cumple $_ $it) })) {
                $ant = Svc-ModoSc $s
                if ($it.Modo -eq 'Disabled') {
                    Set-Service -Name $s.Name -StartupType Disabled
                    try { Stop-Service -Name $s.Name -Force -ErrorAction Stop } catch { }
                } else { Set-Service -Name $s.Name -StartupType Manual }
                [pscustomobject]@{ K = 'svc'; N = $s.Name; Anterior = $ant }
            }
        }
        'pwr' {
            $esq = Get-EsquemaActivo
            $old = Get-EnergiaAC $it.S $it.A
            powercfg /setacvalueindex $esq $it.S $it.A $it.V | Out-Null
            powercfg /setactive $esq | Out-Null
            [pscustomobject]@{ K = 'pwr'; Esq = $esq; S = $it.S; A = $it.A; Anterior = $old }
        }
        'nic' {
            $old = "$((Get-PropRed $it.N).RegistryValue)"
            Set-NicValor $it.N $it.V
            [pscustomobject]@{ K = 'nic'; N = $it.N; Anterior = $old }
        }
        'run' {
            $nuevo = [byte[]](@(3, 0, 0, 0) + [BitConverter]::GetBytes([DateTime]::Now.ToFileTime()))
            Set-RegConRespaldo (RunPath $it.H) $it.N $nuevo 'Binary'
        }
        'hv' {
            $old = Get-HvConfig
            Set-HvConfig 'off'
            [pscustomobject]@{ K = 'hv'; Anterior = $old }
        }
    }
}

function Revertir-Registro($c) {
    switch ($c.K) {
        'reg' {
            if ($c.Existia) { Escribir-Reg $c.P $c.N $c.Anterior $c.TipoAnterior }
            else { Remove-ItemProperty -Path $c.P -Name $c.N -ErrorAction SilentlyContinue }
        }
        'svc' {
            sc.exe config "$($c.N)" start= $($c.Anterior) | Out-Null
            if ($c.Anterior -match 'auto') { try { Start-Service -Name $c.N -ErrorAction Stop } catch { } }
        }
        'pwr' {
            powercfg /setacvalueindex $c.Esq $c.S $c.A $c.Anterior | Out-Null
            powercfg /setactive SCHEME_CURRENT | Out-Null
        }
        'nic' { Set-NicValor $c.N $c.Anterior }
        'hv' { Set-HvConfig $(if ($c.Anterior -in 'error', $null, '') { 'auto' } else { $c.Anterior }) }
    }
}

# Valor por defecto de Windows (cuando no hay respaldo de la app)
function Default-Item($it) {
    switch ($it.K) {
        'reg' {
            if (-not $it.ContainsKey('D')) { return }
            if ($null -eq $it.D) { Remove-ItemProperty -Path $it.P -Name $it.N -ErrorAction SilentlyContinue }
            else { Escribir-Reg $it.P $it.N $it.D $it.T }
        }
        'svc' {
            $def = if ($it.D) { $it.D } else { 'auto' }
            foreach ($s in @(Get-Servicios | Where-Object { $_.Name -like $it.N })) { sc.exe config "$($s.Name)" start= $def | Out-Null }
        }
        'pwr' { powercfg /setacvalueindex SCHEME_CURRENT $it.S $it.A $it.D | Out-Null; powercfg /setactive SCHEME_CURRENT | Out-Null }
        'nic' { if (Get-PropRed $it.N) { Set-NicValor $it.N $it.D } }
        'hv' { Set-HvConfig 'auto' }
        'run' { if ((Get-RegVal (RunPath $it.H) $it.N).Existe) { Escribir-Reg (RunPath $it.H) $it.N ([byte[]](2,0,0,0,0,0,0,0,0,0,0,0)) 'Binary' } }
    }
}

function Reiniciar-NicSiHaceFalta {
    if ($script:NicPendiente) {
        Log "Reiniciando la tarjeta de red (unos segundos sin internet)..." 'warn'
        Restart-NetAdapter -Name $script:NicPendiente
        $script:NicPendiente = $null
    }
}

# ---------------------------------------------------------------- acciones publicas
function Activar-Tweak($t) {
    Limpiar-Cache
    $nuevos = New-Object System.Collections.Generic.List[object]
    foreach ($it in $t.Items) {
        if ((Test-Item $it) -ne 'no') { continue }
        foreach ($r in @(Apply-Item $it)) { if ($r) { $nuevos.Add($r) } }
    }
    if ($nuevos.Count) {
        # @() externo: en PS 5.1 un PSCustomObject suelto no tiene .Count
        $script:Estado[$t.Id] = @(@($script:Estado[$t.Id]) + $nuevos.ToArray() | Where-Object { $_ })
        Guardar-Estado
        Log "ACTIVADO: $($t.Nombre)" 'ok'
    } else { Log "Ya estaba activo: $($t.Nombre)" 'info' }
}

function Desactivar-Tweak($t) {
    Limpiar-Cache
    $regs = @($script:Estado[$t.Id] | Where-Object { $_ })
    if ($regs.Count) {
        [array]::Reverse($regs)
        foreach ($c in $regs) { Revertir-Registro $c }
        $script:Estado.Remove($t.Id)
        Guardar-Estado
        Log "DESACTIVADO (restaurado tu valor anterior): $($t.Nombre)" 'ok'
    } else {
        foreach ($it in $t.Items) { Default-Item $it }
        Log "DESACTIVADO (valor por defecto de Windows): $($t.Nombre)" 'ok'
    }
}

# Revierte solo lo que la app cambio
function Desactivar-Todo {
    foreach ($t in $script:Tweaks) {
        if ($script:Estado[$t.Id].Count) {
            try { Desactivar-Tweak $t } catch { Log "Error al revertir $($t.Nombre): $($_.Exception.Message)" 'error' }
        }
    }
    Reiniciar-NicSiHaceFalta
}

# En portátiles, los ajustes marcados NoPortatil (energía, red) gastan batería: no se recomiendan
function Test-Recomendado($t) { $t.Rec -and -not ($script:EsPortatil -and $t.NoPortatil) }

function Activar-Recomendados {
    foreach ($t in $script:Tweaks | Where-Object { Test-Recomendado $_ }) {
        try { Activar-Tweak $t } catch { Log "Error en $($t.Nombre): $($_.Exception.Message)" 'error' }
    }
    Reiniciar-NicSiHaceFalta
}

# ---------------------------------------------------------------- informacion del PC (cualquier PC)
function Test-Portatil {
    [bool](Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)
}

function Get-InfoPC {
    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    # La GPU real: con resolución activa y de un fabricante conocido (ignora pantallas virtuales)
    $gpus = @(Get-CimInstance Win32_VideoController)
    $vc = $gpus | Sort-Object { -not $_.CurrentHorizontalResolution }, { $_.Name -notmatch 'Radeon|GeForce|RTX|GTX|Arc|Intel|AMD|NVIDIA' } | Select-Object -First 1
    $fab = switch -Regex ($vc.Name) { 'NVIDIA|GeForce|RTX|GTX|Quadro' { 'NVIDIA' } 'AMD|Radeon' { 'AMD' } 'Intel|Arc|Iris|UHD' { 'Intel' } default { 'Otra' } }
    $mem = @(Get-CimInstance Win32_PhysicalMemory)
    $tipoRam = switch (($mem | Select-Object -First 1).SMBIOSMemoryType) { 26 { 'DDR4' } 34 { 'DDR5' } 24 { 'DDR3' } default { '' } }
    $vol = Get-Volume -DriveLetter ($env:SystemDrive.TrimEnd(':')) -ErrorAction SilentlyContinue
    $disco = $null
    try {
        $part = Get-Partition -DriveLetter ($env:SystemDrive.TrimEnd(':')) -ErrorAction Stop
        $disco = Get-PhysicalDisk | Where-Object { $_.DeviceId -eq "$($part.DiskNumber)" } | Select-Object -First 1
    } catch { }
    [pscustomobject]@{
        Cpu        = ($cpu.Name -replace '\s+', ' ').Trim()
        Nucleos    = "$($cpu.NumberOfCores) núcleos / $($cpu.NumberOfLogicalProcessors) hilos"
        Gpu        = $vc.Name
        GpuFab     = $fab
        Pantalla   = if ($vc.CurrentHorizontalResolution) { "{0}x{1} a {2} Hz" -f $vc.CurrentHorizontalResolution, $vc.CurrentVerticalResolution, $vc.CurrentRefreshRate } else { '' }
        RamTotal   = [math]::Round($os.TotalVisibleMemorySize / 1MB)
        RamUsada   = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 1)
        RamTipo    = $tipoRam
        RamMTs     = ($mem | Measure-Object ConfiguredClockSpeed -Minimum).Minimum
        RamModulos = $mem.Count
        DiscoLibre = if ($vol) { [math]::Round($vol.SizeRemaining / 1GB) } else { $null }
        DiscoTotal = if ($vol) { [math]::Round($vol.Size / 1GB) } else { $null }
        DiscoTipo  = if ($disco) { if ($disco.MediaType -eq 'HDD') { 'Disco duro (HDD)' } elseif ($disco.BusType -eq 'NVMe') { 'SSD NVMe' } else { 'SSD' } } else { '' }
        Windows    = ($os.Caption -replace 'Microsoft ', '') + " ($($os.BuildNumber))"
        Horas      = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalHours)
        Plan       = ((powercfg /getactivescheme) -join ' ') -replace '.*\(|\).*', ''
        Portatil   = Test-Portatil
    }
}

# Consejos automáticos según lo que se detectó (sin conocer el PC de antemano)
function Get-Avisos($i) {
    $a = @()
    if ($i.DiscoTotal -and $i.DiscoLibre -lt [math]::Max(20, $i.DiscoTotal * 0.10)) {
        $a += @{ Nivel = 'alto'; T = "Tu disco $env:SystemDrive tiene poco espacio libre ($($i.DiscoLibre) GB)"; C = 'Con el disco casi lleno Windows y los juegos dan tirones. Libera espacio: Configuración > Sistema > Almacenamiento > Archivos temporales, o usa WizTree para ver qué ocupa más.' }
    }
    if ($i.DiscoTipo -like 'Disco duro*') {
        $a += @{ Nivel = 'alto'; T = 'Windows está en un disco duro mecánico (HDD)'; C = 'Es lo que más lento hace a un PC. Pasar Windows a un SSD es la mejora más grande y más barata que existe.' }
    }
    if (($i.RamTipo -eq 'DDR4' -and $i.RamMTs -le 2666) -or ($i.RamTipo -eq 'DDR5' -and $i.RamMTs -le 4800)) {
        $a += @{ Nivel = 'medio'; T = "Tu RAM funciona a $($i.RamMTs) MT/s ($($i.RamTipo))"; C = 'Si en la caja de tu RAM dice una velocidad mayor (por ejemplo 3200 o 3600, o 6000 en DDR5), activa el perfil XMP o EXPO en la BIOS. Es seguro y da rendimiento gratis.' }
    }
    if ($i.RamModulos -eq 1 -and -not $i.Portatil) {
        $a += @{ Nivel = 'medio'; T = 'Tienes un solo módulo de RAM'; C = 'Con dos módulos iguales (doble canal) muchos juegos ganan bastantes FPS. Si tu placa tiene ranuras libres, vale la pena.' }
    }
    if ($i.RamTotal -lt 12) {
        $a += @{ Nivel = 'medio'; T = "Tienes $($i.RamTotal) GB de RAM"; C = 'Para jugar y tener el navegador abierto, 16 GB es lo recomendable hoy. Mientras tanto, usa el Modo Juego y cierra apps antes de jugar.' }
    }
    if ($i.Horas -gt 168) {
        $a += @{ Nivel = 'bajo'; T = "El PC lleva $([math]::Round($i.Horas / 24)) días sin reiniciarse"; C = '"Apagar" con inicio rápido no limpia todo. Reiniciar de vez en cuando libera memoria y aplica actualizaciones.' }
    }
    if ($i.Plan -match 'ahorro|saver|economizador') {
        $a += @{ Nivel = 'medio'; T = 'El plan de energía está en ahorro'; C = 'Limita la velocidad del procesador. Cámbialo a Equilibrado o Alto rendimiento en Configuración > Sistema > Energía (si estás enchufado).' }
    }
    $a
}

# ---------------------------------------------------------------- modo juego
function Activar-ModoJuego($cfg) {
    $c = 0
    foreach ($n in $cfg.modoJuego.cerrarProcesos) {
        foreach ($p in @(Get-Process -Name $n -ErrorAction SilentlyContinue)) {
            try { Stop-Process -Id $p.Id -Force; $c++; Log "Cerrado: $($p.Name)" 'ok' } catch { Log "No se pudo cerrar $($p.Name)" 'warn' }
        }
    }
    foreach ($pat in $cfg.modoJuego.detenerServicios) {
        foreach ($s in @(Get-Service -Name $pat -ErrorAction SilentlyContinue | Where-Object Status -eq 'Running')) {
            try { Stop-Service -Name $s.Name -Force -ErrorAction Stop; Log "Servicio detenido: $($s.Name)" 'ok' } catch { Log "No se pudo detener $($s.Name)" 'warn' }
        }
    }
    # Se guarda que procesos se cambiaron y como estaban, para devolver SOLO esos al volver a normal
    # (Chrome/Edge/WebView2 ya ponen solas algunas pestanas en prioridad minima: esas no se tocan)
    $cambiados = New-Object System.Collections.Generic.List[object]
    function Recordar($p, $tipo) {
        $ini = try { $p.StartTime.Ticks } catch { 0 }
        $cambiados.Add([pscustomobject]@{ Id = $p.Id; Nombre = $p.Name; Inicio = $ini; Antes = "$($p.PriorityClass)"; Tipo = $tipo })
    }
    # Modo eficiencia (prioridad minima + EcoQoS): apps Chromium y de fondo, siguen abiertas
    $e = 0
    foreach ($n in $cfg.modoJuego.eficiencia) {
        foreach ($p in @(Get-Process -Name $n -ErrorAction SilentlyContinue)) {
            $pri = try { "$($p.PriorityClass)" } catch { '' }
            if (-not $pri -or $pri -eq 'Idle') { continue }
            Recordar $p 'eficiencia'
            if (Set-Eficiencia $p.Id $true) { $e++ }
        }
    }
    # Solo prioridad baja: apps donde la eficiencia podria cortar el audio (Discord en llamada)
    $b = 0
    foreach ($n in $cfg.modoJuego.bajarPrioridad) {
        foreach ($p in @(Get-Process -Name $n -ErrorAction SilentlyContinue)) {
            $pri = try { "$($p.PriorityClass)" } catch { '' }
            if (-not $pri -or $pri -in 'Idle', 'BelowNormal') { continue }
            Recordar $p 'prioridad'
            try { $p.PriorityClass = 'BelowNormal'; $b++ } catch { }
        }
    }
    # Si ya habia un Modo Juego activo, se suman los nuevos a la lista guardada
    $previos = @(Leer-ModoJuego)
    ConvertTo-Json -InputObject @($previos + $cambiados.ToArray()) -Depth 3 | Set-Content (Get-RutaModoJuego) -Encoding UTF8
    Log "MODO JUEGO activo: $c cerrados, $e procesos en modo eficiencia, $b en prioridad baja. Navegador y Steam siguen abiertos." 'ok'
}

function Get-RutaModoJuego { Join-Path (Split-Path $script:RutaEstado) 'modojuego.json' }
function Leer-ModoJuego {
    $f = Get-RutaModoJuego
    if (Test-Path $f) { @(Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ }) } else { @() }
}

# Procesos guardados que siguen vivos (mismo Id, nombre y hora de inicio: no otro proceso que reuso el Id)
function Get-ProcesosModoJuego {
    foreach ($r in Leer-ModoJuego) {
        $p = Get-Process -Id $r.Id -ErrorAction SilentlyContinue
        if (-not $p -or $p.Name -ne $r.Nombre) { continue }
        $ini = try { $p.StartTime.Ticks } catch { 0 }
        if ($r.Inicio -and $ini -and $ini -ne $r.Inicio) { continue }
        [pscustomobject]@{ Proceso = $p; Registro = $r }
    }
}

function Desactivar-ModoJuego($cfg) {
    $n2 = 0
    foreach ($x in @(Get-ProcesosModoJuego)) {
        if ($x.Registro.Tipo -eq 'eficiencia') { [void](Set-Eficiencia $x.Proceso.Id $false) }
        try { $x.Proceso.PriorityClass = $x.Registro.Antes; $n2++ } catch { }
    }
    Remove-Item (Get-RutaModoJuego) -ErrorAction SilentlyContinue
    Log "MODO NORMAL: $n2 procesos devueltos a como estaban. Las apps cerradas vuelven cuando las abras." 'ok'
}

function Test-ModoJuegoActivo($cfg) { [bool]@(Get-ProcesosModoJuego).Count }
