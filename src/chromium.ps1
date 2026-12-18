# Apps basadas en Chromium (Electron, CEF, WebView2, navegadores) y modo eficiencia de Windows 11.
# Modo eficiencia = lo mismo que el Administrador de tareas: prioridad minima + EcoQoS
# (Windows le da al proceso menos tiempo de CPU y relojes mas bajos, sin cerrarlo).

if (-not ('OptEco' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class OptEco {
    [StructLayout(LayoutKind.Sequential)]
    public struct PPTS { public uint Version; public uint ControlMask; public uint StateMask; }
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool SetProcessInformation(IntPtr h, int cls, ref PPTS info, int size);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool GetProcessInformation(IntPtr h, int cls, ref PPTS info, int size);
    [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll")] static extern bool SetPriorityClass(IntPtr h, uint cls);
    [DllImport("kernel32.dll")] static extern uint GetPriorityClass(IntPtr h);
    const int ProcessPowerThrottling = 4;
    const uint EXECUTION_SPEED = 1, SET_INFO = 0x0200, QUERY_LIMITED = 0x1000;
    const uint IDLE = 0x40, NORMAL = 0x20;

    // on=true: EcoQoS + prioridad minima. on=false: Windows decide (por defecto) + prioridad normal.
    public static bool Set(int pid, bool on) {
        IntPtr h = OpenProcess(SET_INFO | QUERY_LIMITED, false, pid);
        if (h == IntPtr.Zero) return false;
        try {
            var s = new PPTS { Version = 1, ControlMask = on ? EXECUTION_SPEED : 0, StateMask = on ? EXECUTION_SPEED : 0 };
            bool ok = SetProcessInformation(h, ProcessPowerThrottling, ref s, Marshal.SizeOf(typeof(PPTS)));
            SetPriorityClass(h, on ? IDLE : NORMAL);
            return ok;
        } finally { CloseHandle(h); }
    }

    // 1 = en modo eficiencia, 0 = no, -1 = no se pudo leer
    public static int Get(int pid) {
        IntPtr h = OpenProcess(QUERY_LIMITED, false, pid);
        if (h == IntPtr.Zero) return -1;
        try {
            var s = new PPTS { Version = 1 };
            if (!GetProcessInformation(h, ProcessPowerThrottling, ref s, Marshal.SizeOf(typeof(PPTS)))) return -1;
            return ((s.ControlMask & EXECUTION_SPEED) != 0 && (s.StateMask & EXECUTION_SPEED) != 0 && GetPriorityClass(h) == IDLE) ? 1 : 0;
        } finally { CloseHandle(h); }
    }
}
'@
}

function Set-Eficiencia([int]$id, [bool]$activar) { try { [OptEco]::Set($id, $activar) } catch { $false } }
function Get-Eficiencia([int]$id) { try { [OptEco]::Get($id) } catch { -1 } }

$script:CacheTipoDir = @{}
function Get-TipoChromium([string]$exe) {
    if (-not $exe) { return $null }
    $n = [IO.Path]::GetFileName($exe).ToLower()
    if ($n -eq 'msedgewebview2.exe') { return 'WebView2' }
    if ($n -in 'msedge.exe', 'chrome.exe', 'opera.exe', 'brave.exe', 'vivaldi.exe', 'firefox.exe') { return 'Navegador' }
    $d = [IO.Path]::GetDirectoryName($exe)
    if ($script:CacheTipoDir.ContainsKey($d)) { return $script:CacheTipoDir[$d] }
    $t = $null
    if ((Test-Path "$d\resources\app.asar") -or ((Test-Path "$d\v8_context_snapshot.bin") -and (Test-Path "$d\resources"))) { $t = 'Electron' }
    elseif (Test-Path "$d\libcef.dll") { $t = 'CEF' }
    elseif ((Test-Path "$d\chrome_100_percent.pak") -or (Test-Path "$d\icudtl.dat")) { $t = 'Chromium' }
    $script:CacheTipoDir[$d] = $t
    $t
}

# Lista las apps Chromium abiertas agrupadas. CpuMs = tiempo de CPU acumulado (para calcular % entre dos lecturas).
# Los procesos WebView2 se asignan a la app que los abrio (por ejemplo WhatsApp).
function Get-AppsChromium {
    $procs = @(Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, Name, ExecutablePath)
    $porId = @{}; foreach ($p in $procs) { $porId[[int]$p.ProcessId] = $p }
    $grupos = @{}
    foreach ($p in $procs) {
        $tipo = Get-TipoChromium $p.ExecutablePath
        if (-not $tipo) { continue }
        $app = $p.Name -replace '\.exe$', ''
        $duenoId = $null
        if ($tipo -eq 'WebView2') {
            $c = $p; $i = 0
            while ($c -and $c.Name -ieq 'msedgewebview2.exe' -and $i -lt 10) { $c = $porId[[int]$c.ParentProcessId]; $i++ }
            if ($c -and $c.Name -ine 'msedgewebview2.exe') { $app = $c.Name -replace '\.exe$', ''; $duenoId = [int]$c.ProcessId } else { $app = 'WebView2' }
        }
        if (-not $grupos.ContainsKey($app)) { $grupos[$app] = @{ Tipo = $tipo; Ids = New-Object System.Collections.Generic.List[int]; Dueno = $null } }
        $grupos[$app].Ids.Add([int]$p.ProcessId)
        if ($duenoId -and -not $grupos[$app].Ids.Contains($duenoId)) { $grupos[$app].Ids.Add($duenoId); $grupos[$app].Dueno = $duenoId }
    }
    foreach ($app in $grupos.Keys) {
        $g = $grupos[$app]
        $ram = 0; $cpu = 0.0; $eco = 0; $leidos = 0
        foreach ($id in $g.Ids) {
            $gp = Get-Process -Id $id -ErrorAction SilentlyContinue
            if (-not $gp) { continue }
            $ram += $gp.PrivateMemorySize64
            try { $cpu += $gp.TotalProcessorTime.TotalMilliseconds } catch { }
            $e = Get-Eficiencia $id
            if ($e -ge 0) { $leidos++; if ($e -eq 1) { $eco++ } }
        }
        [pscustomobject]@{
            App = $app; Tipo = $g.Tipo; Ids = @($g.Ids); Procesos = $g.Ids.Count
            RamMB = [math]::Round($ram / 1MB); CpuMs = $cpu
            Eficiencia = $(if ($leidos -and $eco -eq $leidos) { 'si' } elseif ($eco) { 'parcial' } else { 'no' })
        }
    }
}

# Activa o quita el modo eficiencia en todos los procesos de una app (lista de nombres o Ids)
function Set-EficienciaApp($ids, [bool]$activar) {
    $ok = 0
    foreach ($id in $ids) { if (Set-Eficiencia $id $activar) { $ok++ } }
    $ok
}
