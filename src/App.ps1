#Requires -Version 5.1
# Optimizador PC — mejoras seguras y reversibles para Windows 10/11.
# Abrir con "Abrir Optimizador.bat". Todo cambio queda respaldado en %LOCALAPPDATA%\OptimizadorPC.
param([string]$Captura)   # -Captura <carpeta>: guarda imágenes de cada pestaña (para la documentación)

$ErrorActionPreference = 'Stop'
$script:Version = '1.0.0'
$AppDir = $PSScriptRoot
$Raiz = Split-Path $AppDir
$Datos = Join-Path $env:LOCALAPPDATA 'OptimizadorPC'
if (-not (Test-Path $Datos)) { New-Item -ItemType Directory $Datos | Out-Null }
$script:RutaEstado = Join-Path $Datos 'estado.json'
$script:Cfg = Get-Content (Join-Path $Raiz 'config.json') -Raw -Encoding UTF8 | ConvertFrom-Json

function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}
if (-not $Captura -and -not (Test-Admin)) {
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`""
    exit
}

. (Join-Path $AppDir 'catalogo.ps1')
. (Join-Path $AppDir 'motor.ps1')
. (Join-Path $AppDir 'chromium.ps1')
Cargar-Estado
$script:EsPortatil = Test-Portatil

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Optimizador PC" Width="1120" Height="760" MinWidth="940" MinHeight="600"
        WindowStartupLocation="CenterScreen" Background="#0F1117" FontFamily="Segoe UI" Foreground="#E8EAF0">
  <Window.Resources>
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#B6BCCB"/><Setter Property="FontSize" Value="14.5"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="12,2"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="RadioButton">
          <Border x:Name="B" CornerRadius="10" Padding="14,11" Background="Transparent"><ContentPresenter/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#1B1F2A"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="B" Property="Background" Value="#24345A"/><Setter Property="Foreground" Value="White"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="White"/><Setter Property="Background" Value="#3B82F6"/>
      <Setter Property="FontSize" Value="14"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,10,0"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="B" CornerRadius="10" Padding="20,11" Background="{TemplateBinding Background}"><ContentPresenter HorizontalAlignment="Center"/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.88"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="BtnSec" TargetType="Button" BasedOn="{StaticResource Btn}"><Setter Property="Background" Value="#262B38"/></Style>
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Grid Width="50" Height="26">
            <Border x:Name="T" CornerRadius="13" Background="#3A3F4C"/>
            <Ellipse x:Name="K" Width="20" Height="20" Fill="White" HorizontalAlignment="Left" Margin="3,0,0,0"/>
          </Grid>
          <ControlTemplate.Triggers>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="T" Property="Background" Value="#22C55E"/><Setter TargetName="K" Property="HorizontalAlignment" Value="Right"/><Setter TargetName="K" Property="Margin" Value="0,0,3,0"/></Trigger>
            <Trigger Property="IsChecked" Value="{x:Null}"><Setter TargetName="T" Property="Background" Value="#D97706"/><Setter TargetName="K" Property="HorizontalAlignment" Value="Center"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.35"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value></Setter>
    </Style>
    <Style x:Key="H1" TargetType="TextBlock"><Setter Property="FontSize" Value="27"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Margin" Value="0,0,0,4"/></Style>
    <Style x:Key="Sub" TargetType="TextBlock"><Setter Property="FontSize" Value="13.5"/><Setter Property="Foreground" Value="#9AA1B2"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="Margin" Value="0,0,0,18"/></Style>
  </Window.Resources>

  <Grid Background="#0F1117">
    <Grid.ColumnDefinitions><ColumnDefinition Width="240"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>

    <Border Background="#13161E" BorderBrush="#1F2330" BorderThickness="0,0,1,0">
      <DockPanel>
        <StackPanel DockPanel.Dock="Top" Margin="24,26,24,18">
          <TextBlock Text="Optimizador PC" FontSize="21" FontWeight="Bold" Foreground="White"/>
          <TextBlock x:Name="TxtVersion" FontSize="11.5" Foreground="#7C8395" Margin="0,3,0,0"/>
        </StackPanel>
        <Border DockPanel.Dock="Top" Margin="18,0,18,14" CornerRadius="10" Background="#1B1F2A" BorderBrush="#2A2F3D" BorderThickness="1">
          <Grid>
            <TextBlock x:Name="PhBuscar" Text="Buscar ajuste..." Foreground="#6B7280" FontSize="13" Margin="12,9" IsHitTestVisible="False"/>
            <TextBox x:Name="TxtBuscar" Background="Transparent" BorderThickness="0" Foreground="White" CaretBrush="White" FontSize="13" Padding="9,8"/>
          </Grid>
        </Border>
        <Border DockPanel.Dock="Bottom" Margin="18" Padding="14,12" CornerRadius="10" Background="#1A2233">
          <TextBlock x:Name="TxtLateral" FontSize="12" Foreground="#A9B8D6" TextWrapping="Wrap" LineHeight="18"/>
        </Border>
        <StackPanel>
          <RadioButton x:Name="NavInicio" Style="{StaticResource Nav}" GroupName="nav" IsChecked="True" Content="Inicio"/>
          <RadioButton x:Name="NavJuego" Style="{StaticResource Nav}" GroupName="nav" Content="Modo Juego"/>
          <RadioButton x:Name="NavApps" Style="{StaticResource Nav}" GroupName="nav" Content="Apps en segundo plano"/>
          <RadioButton x:Name="NavOpt" Style="{StaticResource Nav}" GroupName="nav" Content="Ajustes avanzados"/>
          <RadioButton x:Name="NavTips" Style="{StaticResource Nav}" GroupName="nav" Content="Consejos"/>
        </StackPanel>
      </DockPanel>
    </Border>

    <Grid Grid.Column="1">
      <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="112"/></Grid.RowDefinitions>

      <!-- INICIO -->
      <ScrollViewer x:Name="PanInicio" VerticalScrollBarVisibility="Auto" Padding="36,28">
        <StackPanel>
          <TextBlock Style="{StaticResource H1}" Text="Tu PC"/>
          <TextBlock Style="{StaticResource Sub}" Text="Esto es lo que encontré en tu computador. Nada cambia hasta que pulses un botón, y todo se puede deshacer."/>
          <WrapPanel x:Name="Tarjetas"/>
          <Border Background="#16213A" BorderBrush="#2B4A80" BorderThickness="1" CornerRadius="14" Padding="26,22" Margin="0,8,0,0">
            <StackPanel>
              <TextBlock Text="Optimización" FontSize="13" FontWeight="SemiBold" Foreground="#8FB3FF"/>
              <TextBlock x:Name="TxtEstadoOpt" FontSize="24" FontWeight="Bold" Margin="0,6,0,4"/>
              <TextBlock x:Name="TxtEstadoOptSub" FontSize="13" Foreground="#A9B8D6" TextWrapping="Wrap"/>
              <Grid Margin="0,14,0,0" Height="8">
                <Border CornerRadius="4" Background="#243150"/>
                <Border x:Name="Barra" CornerRadius="4" Background="#3B82F6" HorizontalAlignment="Left" Width="0"/>
              </Grid>
              <WrapPanel Margin="0,20,0,0">
                <Button x:Name="BtnOptimizar" Style="{StaticResource Btn}" Content="Optimizar mi PC" FontSize="16"/>
                <Button x:Name="BtnDeshacer" Style="{StaticResource BtnSec}" Content="Deshacer todo"/>
              </WrapPanel>
            </StackPanel>
          </Border>
          <TextBlock Text="Recomendaciones para tu PC" FontSize="17" FontWeight="SemiBold" Margin="0,26,0,10"/>
          <StackPanel x:Name="ListaAvisos"/>
        </StackPanel>
      </ScrollViewer>

      <!-- MODO JUEGO -->
      <ScrollViewer x:Name="PanJuego" VerticalScrollBarVisibility="Auto" Padding="36,28" Visibility="Collapsed">
        <StackPanel>
          <TextBlock Style="{StaticResource H1}" Text="Modo Juego"/>
          <TextBlock Style="{StaticResource Sub}" Text="Actívalo antes de jugar. Pone en modo eficiencia al navegador, Steam, WhatsApp y otras apps de fondo SIN cerrarlas, para que no le quiten procesador al juego. Al terminar, vuelve a normal y todo queda exactamente como estaba."/>
          <Border x:Name="CardJuego" Background="#161A24" CornerRadius="14" Padding="26,22">
            <StackPanel>
              <TextBlock x:Name="TxtModo" Text="Modo normal" FontSize="24" FontWeight="Bold"/>
              <TextBlock x:Name="TxtModoSub" FontSize="13" Foreground="#9AA1B2" Margin="0,6,0,0" TextWrapping="Wrap"/>
              <WrapPanel Margin="0,18,0,0">
                <Button x:Name="BtnJuegoOn" Style="{StaticResource Btn}" Content="Activar Modo Juego" FontSize="16" Background="#16A34A"/>
                <Button x:Name="BtnJuegoOff" Style="{StaticResource BtnSec}" Content="Volver a normal" FontSize="15"/>
              </WrapPanel>
            </StackPanel>
          </Border>
          <TextBlock Text="Apps que pasan a modo eficiencia (si están abiertas)" FontSize="14" FontWeight="SemiBold" Margin="0,22,0,8"/>
          <TextBlock x:Name="TxtListaJuego" Foreground="#9AA1B2" TextWrapping="Wrap" LineHeight="20"/>
          <TextBlock Style="{StaticResource Sub}" Margin="0,16,0,0" Text="Puedes cambiar esta lista en el archivo config.json, en la carpeta de la app."/>
        </StackPanel>
      </ScrollViewer>

      <!-- APPS EN SEGUNDO PLANO -->
      <ScrollViewer x:Name="PanApps" VerticalScrollBarVisibility="Auto" Padding="36,28" Visibility="Collapsed">
        <StackPanel>
          <TextBlock Style="{StaticResource H1}" Text="Apps en segundo plano"/>
          <TextBlock Style="{StaticResource Sub}" Text="Muchas apps (Discord, WhatsApp, Steam, navegadores) están hechas con Chromium: abren varios procesos y gastan memoria y procesador aunque no las uses. Aquí ves cuánto gasta cada una y puedes ponerla en modo eficiencia o cerrarla. Se actualiza cada 4 segundos."/>
          <WrapPanel Margin="0,0,0,12">
            <Button x:Name="BtnChrRefrescar" Style="{StaticResource BtnSec}" Content="Actualizar"/>
            <Button x:Name="BtnChrTodas" Style="{StaticResource Btn}" Content="Eficiencia a todas"/>
            <Button x:Name="BtnChrNinguna" Style="{StaticResource BtnSec}" Content="Quitar eficiencia a todas"/>
          </WrapPanel>
          <WrapPanel x:Name="ResumenChr" Margin="0,0,0,10"/>
          <StackPanel x:Name="ListaChr"/>
        </StackPanel>
      </ScrollViewer>

      <!-- AJUSTES AVANZADOS -->
      <ScrollViewer x:Name="PanOpt" VerticalScrollBarVisibility="Auto" Padding="36,28" Visibility="Collapsed">
        <StackPanel>
          <TextBlock Style="{StaticResource H1}" Text="Ajustes avanzados"/>
          <TextBlock Style="{StaticResource Sub}" Text="Cada mejora se activa o desactiva por separado. Al apagarla vuelve exactamente al valor que tenías antes. Verde = activa. Solo se muestran las que aplican a tu PC."/>
          <TextBlock x:Name="TxtSinResultados" Text="Ningún ajuste coincide con la búsqueda." FontSize="14" Foreground="#9AA1B2" Margin="0,8,0,0" Visibility="Collapsed"/>
          <StackPanel x:Name="ListaTweaks"/>
          <TextBlock x:Name="TxtOcultos" FontSize="12" Foreground="#6B7280" Margin="0,14,0,0" TextWrapping="Wrap"/>
        </StackPanel>
      </ScrollViewer>

      <!-- CONSEJOS -->
      <ScrollViewer x:Name="PanTips" VerticalScrollBarVisibility="Auto" Padding="36,28" Visibility="Collapsed">
        <StackPanel>
          <TextBlock Style="{StaticResource H1}" Text="Consejos"/>
          <TextBlock Style="{StaticResource Sub}" Text="Cosas que valen la pena y que haces tú (la app no las cambia)."/>
          <StackPanel x:Name="ListaTips"/>
        </StackPanel>
      </ScrollViewer>

      <Border Grid.Row="1" Background="#0B0D12" BorderBrush="#1F2330" BorderThickness="0,1,0,0">
        <DockPanel>
          <TextBlock DockPanel.Dock="Top" Text="ACTIVIDAD" FontSize="10" FontWeight="Bold" Foreground="#5E6577" Margin="36,10,0,4"/>
          <ScrollViewer x:Name="LogScroll" VerticalScrollBarVisibility="Auto" Padding="36,0,36,10"><StackPanel x:Name="LogPanel"/></ScrollViewer>
        </DockPanel>
      </Border>
    </Grid>
  </Grid>
</Window>
'@

$W = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$UI = @{}
$xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object {
    $n = $_.Attributes | Where-Object { $_.LocalName -eq 'Name' } | Select-Object -First 1
    $UI[$n.Value] = $W.FindName($n.Value)
}
$script:Conv = New-Object System.Windows.Media.BrushConverter
function Brush($hex) { $script:Conv.ConvertFromString($hex) }
function Pump { $W.Dispatcher.Invoke([action] {}, [System.Windows.Threading.DispatcherPriority]::Background) }

$script:LogFn = {
    param($m, $nivel)
    $color = switch ($nivel) { 'ok' { '#4ADE80' } 'warn' { '#FBBF24' } 'error' { '#F87171' } default { '#9AA1B2' } }
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = "{0:HH:mm:ss}  {1}" -f (Get-Date), $m; $tb.Foreground = Brush $color
    $tb.FontFamily = 'Consolas'; $tb.FontSize = 12; $tb.TextWrapping = 'Wrap'
    [void]$UI.LogPanel.Children.Add($tb); $UI.LogScroll.ScrollToEnd(); Pump
}
function Ejecutar([scriptblock]$accion) {
    $W.Cursor = [System.Windows.Input.Cursors]::Wait
    try { & $accion } catch { Log "Error: $($_.Exception.Message)" 'error' } finally { $W.Cursor = $null }
}

# ---------------------------------------------------------------- navegación
$paneles = [ordered]@{ NavInicio = 'PanInicio'; NavJuego = 'PanJuego'; NavApps = 'PanApps'; NavOpt = 'PanOpt'; NavTips = 'PanTips' }
foreach ($nav in $paneles.Keys) {
    $UI[$nav].Tag = $paneles[$nav]
    $UI[$nav].Add_Checked({ param($s, $e) foreach ($p in $paneles.Values) { $UI[$p].Visibility = 'Collapsed' }; $UI[$s.Tag].Visibility = 'Visible' })
}

# ---------------------------------------------------------------- piezas visuales
function Nuevo-Texto($texto, $tam = 13, $color = '#E8EAF0', $peso = 'Normal') {
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $texto; $t.FontSize = $tam; $t.Foreground = Brush $color; $t.FontWeight = $peso; $t.TextWrapping = 'Wrap'
    $t
}
function Nueva-Etiqueta($texto, $fondo, $color) {
    $b = New-Object System.Windows.Controls.Border
    $b.Background = Brush $fondo; $b.CornerRadius = 5; $b.Padding = '7,2'; $b.Margin = '0,0,6,0'
    $b.Child = Nuevo-Texto $texto 10.5 $color 'SemiBold'
    $b
}
function Nueva-Tarjeta($titulo, $valor, $nota, $colorValor = '#FFFFFF', $ancho = 255) {
    $b = New-Object System.Windows.Controls.Border
    $b.Background = Brush '#161A24'; $b.CornerRadius = 12; $b.Padding = '18,14'; $b.Margin = '0,0,12,12'; $b.Width = $ancho
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((Nuevo-Texto $titulo 11.5 '#7C8395' 'SemiBold'))
    $v = Nuevo-Texto $valor 16 $colorValor 'SemiBold'; $v.Margin = '0,5,0,2'
    [void]$sp.Children.Add($v)
    if ($nota) { [void]$sp.Children.Add((Nuevo-Texto $nota 12 '#9AA1B2')) }
    $b.Child = $sp
    $b
}
function Nueva-Metrica($titulo, $valor) {
    $sp = New-Object System.Windows.Controls.StackPanel; $sp.Margin = '0,0,26,0'
    [void]$sp.Children.Add((Nuevo-Texto $titulo 11 '#7C8395' 'SemiBold'))
    [void]$sp.Children.Add((Nuevo-Texto $valor 17 '#FFFFFF' 'Bold'))
    $sp
}

# Minúsculas y sin tildes, para que la búsqueda encuentre igual "energía" y "ENERGIA"
function Normalizar([string]$s) {
    $d = $s.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD)
    -join ($d.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })
}

# ---------------------------------------------------------------- ajustes avanzados
$script:Filas = @{}; $script:CabCat = @{}
$TweakPorId = @{}; foreach ($t in $script:Tweaks) { $TweakPorId[$t.Id] = $t }

function Construir-Lista {
    $UI.ListaTweaks.Children.Clear()
    foreach ($cat in $script:Categorias) {
        $h = New-Object System.Windows.Controls.StackPanel; $h.Orientation = 'Horizontal'; $h.Margin = '0,20,0,10'
        $ico = Nuevo-Texto ([string]$cat.Icono) 16 '#8FB3FF'; $ico.FontFamily = 'Segoe MDL2 Assets'; $ico.Margin = '0,2,10,0'
        [void]$h.Children.Add($ico); [void]$h.Children.Add((Nuevo-Texto $cat.Nombre 16 '#FFFFFF' 'SemiBold'))
        [void]$UI.ListaTweaks.Children.Add($h); $script:CabCat[$cat.Id] = $h

        foreach ($t in $script:Tweaks | Where-Object { $_.Cat -eq $cat.Id }) {
            $card = New-Object System.Windows.Controls.Border
            $card.Background = Brush '#161A24'; $card.CornerRadius = 12; $card.Padding = '18,14'; $card.Margin = '0,0,0,8'
            $g = New-Object System.Windows.Controls.Grid
            foreach ($ancho in '*', 'Auto', 'Auto') {
                $cd = New-Object System.Windows.Controls.ColumnDefinition
                $cd.Width = if ($ancho -eq '*') { New-Object System.Windows.GridLength 1, 'Star' } else { [System.Windows.GridLength]::Auto }
                $g.ColumnDefinitions.Add($cd)
            }
            $izq = New-Object System.Windows.Controls.StackPanel
            $fila1 = New-Object System.Windows.Controls.WrapPanel
            $nom = Nuevo-Texto $t.Nombre 14.5 '#FFFFFF' 'SemiBold'; $nom.Margin = '0,0,10,0'
            [void]$fila1.Children.Add($nom)
            if (Test-Recomendado $t) { [void]$fila1.Children.Add((Nueva-Etiqueta 'Recomendado' '#14324F' '#7DB7FF')) }
            if ($t.Tag) { [void]$fila1.Children.Add((Nueva-Etiqueta $t.Tag '#2A2238' '#C4A7F5')) }
            if ($script:EsPortatil -and $t.NoPortatil) { [void]$fila1.Children.Add((Nueva-Etiqueta 'Gasta batería en portátil' '#3A2A12' '#F5C46A')) }
            [void]$izq.Children.Add($fila1)
            $desc = Nuevo-Texto $t.Desc 12.5 '#9AA1B2'; $desc.Margin = '0,5,20,0'
            [void]$izq.Children.Add($desc)
            [void]$g.Children.Add($izq)

            $est = Nuevo-Texto '' 12 '#9AA1B2'
            $est.VerticalAlignment = 'Center'; $est.Margin = '0,0,16,0'; $est.TextAlignment = 'Right'; $est.Width = 140
            [System.Windows.Controls.Grid]::SetColumn($est, 1); [void]$g.Children.Add($est)

            $sw = New-Object System.Windows.Controls.CheckBox
            $sw.Style = $W.FindResource('Switch'); $sw.Tag = $t.Id
            [System.Windows.Controls.Grid]::SetColumn($sw, 2)
            $sw.Add_Click({ param($s, $e) Cambiar-Tweak $s })
            [void]$g.Children.Add($sw)

            $card.Child = $g
            [void]$UI.ListaTweaks.Children.Add($card)
            $script:Filas[$t.Id] = @{ Switch = $sw; Estado = $est; Card = $card; Aplica = $true
                Texto = Normalizar ("$($t.Nombre) $($t.Desc) $($t.Tag) $($cat.Nombre)") }
        }
    }
}

function Refrescar-Fila($t) {
    $f = $script:Filas[$t.Id]
    $e = Get-EstadoTweak $t
    $f.Aplica = $e.Estado -ne 'na'
    switch ($e.Estado) {
        'activo'   { $f.Switch.IsChecked = $true; $f.Estado.Text = 'Activa'; $f.Estado.Foreground = Brush '#4ADE80' }
        'inactivo' { $f.Switch.IsChecked = $false; $f.Estado.Text = 'Desactivada'; $f.Estado.Foreground = Brush '#7C8395' }
        'parcial'  { $f.Switch.IsChecked = $null; $f.Estado.Text = 'A medias'; $f.Estado.Foreground = Brush '#FBBF24' }
        'na'       { $f.Switch.IsChecked = $false }
    }
    if ($t.Items[0].K -eq 'hv' -and $f.Aplica -and (Test-HvPendiente)) {
        $f.Estado.Text = if ($e.Estado -eq 'activo') { 'Se apaga al reiniciar' } else { 'Se prende al reiniciar' }
        $f.Estado.Foreground = Brush '#FBBF24'
    }
    $e.Estado
}

# Muestra solo las mejoras que aplican al PC y coinciden con la búsqueda
function Filtrar-Lista([string]$q) {
    $palabras = @((Normalizar $q) -split '\s+' | Where-Object { $_ })
    $visibles = 0; $ocultos = 0
    foreach ($cat in $script:Categorias) {
        $hay = $false
        foreach ($t in $script:Tweaks | Where-Object { $_.Cat -eq $cat.Id }) {
            $f = $script:Filas[$t.Id]
            if (-not $f.Aplica) { $f.Card.Visibility = 'Collapsed'; $ocultos++; continue }
            $ok = $true
            foreach ($p in $palabras) { if ($f.Texto -notlike "*$p*") { $ok = $false; break } }
            $f.Card.Visibility = if ($ok) { 'Visible' } else { 'Collapsed' }
            if ($ok) { $hay = $true; $visibles++ }
        }
        $script:CabCat[$cat.Id].Visibility = if ($hay) { 'Visible' } else { 'Collapsed' }
    }
    $UI.TxtSinResultados.Visibility = if ($visibles) { 'Collapsed' } else { 'Visible' }
    $UI.TxtOcultos.Text = if ($ocultos) { "$ocultos ajustes no se muestran porque no aplican a tu PC (por ejemplo, programas que no tienes instalados)." } else { '' }
}

function Refrescar-Todo {
    Limpiar-Cache
    $script:Activas = 0; $script:Recomendadas = 0; $script:RecActivas = 0
    foreach ($t in $script:Tweaks) {
        $r = Refrescar-Fila $t
        if ($r -eq 'na') { continue }
        if ($r -eq 'activo') { $script:Activas++ }
        if (Test-Recomendado $t) { $script:Recomendadas++; if ($r -eq 'activo') { $script:RecActivas++ } }
    }
    Filtrar-Lista $UI.TxtBuscar.Text
    Refrescar-EstadoOpt
}

function Refrescar-EstadoOpt {
    $total = [math]::Max(1, $script:Recomendadas)
    $UI.Barra.Width = 0
    $UI.Barra.Tag = $script:RecActivas / $total
    if ($script:RecActivas -ge $script:Recomendadas) {
        $UI.TxtEstadoOpt.Text = 'Tu PC ya está optimizado'
        $UI.TxtEstadoOptSub.Text = "Las $($script:Recomendadas) mejoras recomendadas están activas. Si algo no te gusta, pulsa Deshacer todo o apaga una mejora en Ajustes avanzados."
        $UI.BtnOptimizar.Content = 'Volver a revisar'
    } else {
        $UI.TxtEstadoOpt.Text = "$($script:RecActivas) de $($script:Recomendadas) mejoras recomendadas activas"
        $UI.TxtEstadoOptSub.Text = 'Pulsa "Optimizar mi PC" para activar las que faltan. Se crea un punto de restauración antes, y cada cambio se puede deshacer.'
        $UI.BtnOptimizar.Content = 'Optimizar mi PC'
    }
    $cambiadas = @($script:Estado.Keys | Where-Object { $script:Estado[$_].Count }).Count
    $UI.TxtLateral.Text = "Mejoras activas: $($script:Activas)`nHechas por la app: $cambiadas`n`nTodo se puede deshacer."
    $W.Dispatcher.BeginInvoke([action] {
        $ancho = ($UI.Barra.Parent).ActualWidth
        if ($ancho -gt 0) { $UI.Barra.Width = $ancho * [double]$UI.Barra.Tag }
    }, [System.Windows.Threading.DispatcherPriority]::Loaded) | Out-Null
}

function Cambiar-Tweak($sw) {
    $t = $TweakPorId[$sw.Tag]
    $quiere = $sw.IsChecked -ne $false
    if ($quiere -and $t.Confirmar) {
        if ([System.Windows.MessageBox]::Show($t.Confirmar, $t.Nombre, 'YesNo', 'Warning') -ne 'Yes') { Refrescar-Todo; return }
    }
    Ejecutar {
        if ($quiere) { Activar-Tweak $t } else { Desactivar-Tweak $t }
        Reiniciar-NicSiHaceFalta
        if ($t.Items[0].K -eq 'hv') { Log 'Guardado. Reinicia el PC para que el cambio tenga efecto.' 'warn' }
    }
    Refrescar-Todo
}

# ---------------------------------------------------------------- inicio
function Construir-Inicio {
    $i = Get-InfoPC
    $UI.Tarjetas.Children.Clear()
    [void]$UI.Tarjetas.Children.Add((Nueva-Tarjeta 'PROCESADOR' $i.Cpu $i.Nucleos))
    [void]$UI.Tarjetas.Children.Add((Nueva-Tarjeta 'TARJETA GRÁFICA' $i.Gpu $i.Pantalla))
    $ramNota = (@("$($i.RamTipo) a $($i.RamMTs) MT/s", "$($i.RamModulos) módulo(s)") | Where-Object { $_ -notmatch '^ a  MT' }) -join ' · '
    [void]$UI.Tarjetas.Children.Add((Nueva-Tarjeta 'MEMORIA RAM' "$($i.RamTotal) GB" $ramNota))
    if ($i.DiscoTotal) {
        $pct = $i.DiscoLibre / $i.DiscoTotal
        $col = if ($pct -lt 0.10) { '#F87171' } elseif ($pct -lt 0.2) { '#FBBF24' } else { '#FFFFFF' }
        [void]$UI.Tarjetas.Children.Add((Nueva-Tarjeta "DISCO $env:SystemDrive" "$($i.DiscoLibre) GB libres" "de $($i.DiscoTotal) GB · $($i.DiscoTipo)" $col))
    }
    $tipo = if ($i.Portatil) { 'Portátil (con batería)' } else { 'PC de escritorio' }
    [void]$UI.Tarjetas.Children.Add((Nueva-Tarjeta 'WINDOWS' $i.Windows $tipo))
    $UI.ListaAvisos.Children.Clear()
    $avisos = @(Get-Avisos $i)
    if (-not $avisos.Count) { [void]$UI.ListaAvisos.Children.Add((Nuevo-Texto 'Todo se ve bien. No encontré problemas en tu PC.' 13.5 '#4ADE80')) }
    foreach ($a in $avisos) { [void]$UI.ListaAvisos.Children.Add((Tarjeta-Consejo $a.T $a.C $a.Nivel)) }
    $script:InfoPC = $i
    $UI.TxtVersion.Text = "v$script:Version · " + ($(if ($i.Portatil) { 'portátil' } else { 'escritorio' }))
}

function Tarjeta-Consejo($titulo, $cuerpo, $nivel) {
    $b = New-Object System.Windows.Controls.Border
    $b.Background = Brush '#161A24'; $b.CornerRadius = 12; $b.Padding = '18,14'; $b.Margin = '0,0,0,10'
    $col = switch ("$nivel".ToLower()) { 'alto' { '#F87171' } 'medio' { '#FBBF24' } default { '#5B8DEF' } }
    $b.BorderBrush = Brush $col; $b.BorderThickness = '4,0,0,0'
    $sp = New-Object System.Windows.Controls.StackPanel
    [void]$sp.Children.Add((Nuevo-Texto $titulo 14.5 '#FFFFFF' 'SemiBold'))
    $tx = Nuevo-Texto $cuerpo 12.5 '#B9BFCC'; $tx.Margin = '0,6,0,0'; $tx.LineHeight = 20
    [void]$sp.Children.Add($tx)
    $b.Child = $sp
    $b
}

$UI.BtnOptimizar.Add_Click({
    if ($script:RecActivas -ge $script:Recomendadas) { Ejecutar { Refrescar-Todo; Construir-Inicio; Log 'Revisado: todo sigue optimizado.' 'ok' }; return }
    $msg = "Se activarán $($script:Recomendadas - $script:RecActivas) mejoras seguras para tu PC.`n`n- Antes se crea un punto de restauración de Windows.`n- Cada cambio queda guardado y se puede deshacer con un botón.`n- No se borra nada ni se desinstala nada.`n`n¿Continuar?"
    if ([System.Windows.MessageBox]::Show($msg, 'Optimizar mi PC', 'YesNo', 'Question') -ne 'Yes') { return }
    Ejecutar {
        Log 'Creando punto de restauración...' 'info'
        try { Checkpoint-Computer -Description 'Antes de Optimizador PC' -RestorePointType MODIFY_SETTINGS; Log 'Punto de restauración creado.' 'ok' }
        catch { Log 'No se pudo crear el punto de restauración (Windows permite uno cada 24 h, o está desactivado). Igual todos los cambios quedan respaldados en la app.' 'warn' }
        Log 'Aplicando mejoras...' 'info'
        Activar-Recomendados
        Log 'Listo. Reinicia el PC para que todo tome efecto.' 'ok'
    }
    Refrescar-Todo
})
$UI.BtnDeshacer.Add_Click({
    if ([System.Windows.MessageBox]::Show('Se deshará todo lo que cambió la app y tu PC quedará como estaba antes. ¿Continuar?', 'Deshacer todo', 'YesNo', 'Question') -ne 'Yes') { return }
    Ejecutar { Log 'Deshaciendo los cambios...' 'info'; Desactivar-Todo; Log 'Todo quedó como antes. Reinicia el PC.' 'ok' }
    Refrescar-Todo
})

# ---------------------------------------------------------------- modo juego
function Refrescar-ModoJuego {
    if (Test-ModoJuegoActivo $script:Cfg) {
        $UI.TxtModo.Text = 'Modo Juego ACTIVO'; $UI.TxtModo.Foreground = Brush '#4ADE80'
        $UI.TxtModoSub.Text = 'Las apps de fondo están en modo eficiencia. Cuando termines de jugar, pulsa "Volver a normal".'
        $UI.CardJuego.Background = Brush '#12261A'
    } else {
        $UI.TxtModo.Text = 'Modo normal'; $UI.TxtModo.Foreground = Brush '#E8EAF0'
        $UI.TxtModoSub.Text = 'Actívalo justo antes de abrir tu juego.'
        $UI.CardJuego.Background = Brush '#161A24'
    }
}
$UI.BtnJuegoOn.Add_Click({ Ejecutar { Activar-ModoJuego $script:Cfg }; Refrescar-ModoJuego })
$UI.BtnJuegoOff.Add_Click({ Ejecutar { Desactivar-ModoJuego $script:Cfg }; Refrescar-ModoJuego })

# ---------------------------------------------------------------- apps en segundo plano (Chromium)
$script:ChrPrev = @{}; $script:ChrIds = @{}
function Construir-Chromium {
    $ahora = Get-Date
    $apps = @(Get-AppsChromium | Sort-Object RamMB -Descending)
    $nuc = [Environment]::ProcessorCount
    $UI.ListaChr.Children.Clear(); $UI.ResumenChr.Children.Clear(); $script:ChrIds = @{}
    $totRam = 0; $totCpu = 0.0; $totProc = 0; $midiendo = $false
    foreach ($a in $apps) {
        $pct = $null
        $prev = $script:ChrPrev[$a.App]
        if ($prev) { $ms = ($ahora - $prev.T).TotalMilliseconds; if ($ms -gt 500) { $pct = [math]::Max(0, [math]::Round(100 * ($a.CpuMs - $prev.Cpu) / ($ms * $nuc), 1)) } } else { $midiendo = $true }
        $script:ChrPrev[$a.App] = @{ Cpu = $a.CpuMs; T = $ahora }
        $script:ChrIds[$a.App] = $a.Ids
        $totRam += $a.RamMB; $totProc += $a.Procesos; if ($pct) { $totCpu += $pct }

        $card = New-Object System.Windows.Controls.Border
        $card.Background = Brush '#161A24'; $card.CornerRadius = 12; $card.Padding = '18,12'; $card.Margin = '0,0,0,8'
        $g = New-Object System.Windows.Controls.Grid
        foreach ($ancho in 220, 0, 140, -1) {
            $cd = New-Object System.Windows.Controls.ColumnDefinition
            $cd.Width = if ($ancho -gt 0) { New-Object System.Windows.GridLength $ancho } elseif ($ancho -eq 0) { New-Object System.Windows.GridLength 1, 'Star' } else { [System.Windows.GridLength]::Auto }
            $g.ColumnDefinitions.Add($cd)
        }
        $izq = New-Object System.Windows.Controls.StackPanel; $izq.VerticalAlignment = 'Center'
        [void]$izq.Children.Add((Nuevo-Texto $a.App 14.5 '#FFFFFF' 'SemiBold'))
        $tg = New-Object System.Windows.Controls.WrapPanel; $tg.Margin = '0,4,0,0'
        [void]$tg.Children.Add((Nueva-Etiqueta $a.Tipo '#1D2430' '#8FA3BF')); [void]$izq.Children.Add($tg)
        [void]$g.Children.Add($izq)
        $met = New-Object System.Windows.Controls.WrapPanel; $met.VerticalAlignment = 'Center'
        [void]$met.Children.Add((Nueva-Metrica 'PROCESOS' $a.Procesos))
        [void]$met.Children.Add((Nueva-Metrica 'MEMORIA' ("{0:N1} GB" -f ($a.RamMB / 1024))))
        $mc = Nueva-Metrica 'PROCESADOR' $(if ($null -ne $pct) { "$pct %" } else { 'midiendo...' })
        if ($pct -ge 2) { $mc.Children[1].Foreground = Brush '#F87171' } elseif ($pct -ge 0.5) { $mc.Children[1].Foreground = Brush '#FBBF24' }
        [void]$met.Children.Add($mc)
        [System.Windows.Controls.Grid]::SetColumn($met, 1); [void]$g.Children.Add($met)
        $est = switch ($a.Eficiencia) { 'si' { @('Eficiencia: sí', '#4ADE80') } 'parcial' { @('Eficiencia: a medias', '#FBBF24') } default { @('Eficiencia: no', '#7C8395') } }
        $te = Nuevo-Texto $est[0] 12 $est[1]; $te.VerticalAlignment = 'Center'; $te.TextAlignment = 'Right'; $te.Margin = '0,0,14,0'
        [System.Windows.Controls.Grid]::SetColumn($te, 2); [void]$g.Children.Add($te)
        $acc = New-Object System.Windows.Controls.StackPanel; $acc.Orientation = 'Horizontal'; $acc.VerticalAlignment = 'Center'
        $sw = New-Object System.Windows.Controls.CheckBox
        $sw.Style = $W.FindResource('Switch'); $sw.Tag = $a.App; $sw.IsChecked = ($a.Eficiencia -eq 'si'); $sw.Margin = '0,0,12,0'; $sw.ToolTip = 'Modo eficiencia'
        $sw.Add_Click({ param($s, $e)
            $n = Set-EficienciaApp $script:ChrIds[$s.Tag] ([bool]$s.IsChecked)
            Log ("Modo eficiencia {0} en {1} ({2} procesos)." -f $(if ($s.IsChecked) { 'activado' } else { 'quitado' }), $s.Tag, $n) 'ok'
            Construir-Chromium })
        [void]$acc.Children.Add($sw)
        $btnCerrar = New-Object System.Windows.Controls.Button
        $btnCerrar.Content = 'Cerrar'; $btnCerrar.Style = $W.FindResource('BtnSec'); $btnCerrar.FontSize = 12; $btnCerrar.Margin = 0; $btnCerrar.Tag = $a.App
        $btnCerrar.Add_Click({ param($s, $e)
            if ([System.Windows.MessageBox]::Show("¿Cerrar $($s.Tag) y todos sus procesos? Si tienes algo sin guardar en esa app, guárdalo antes.", 'Cerrar app', 'YesNo', 'Question') -ne 'Yes') { return }
            $c = 0; foreach ($id in $script:ChrIds[$s.Tag]) { try { Stop-Process -Id $id -Force -ErrorAction Stop; $c++ } catch { } }
            Log "Cerrado $($s.Tag) ($c procesos)." 'ok'; Start-Sleep -Milliseconds 800; Construir-Chromium })
        [void]$acc.Children.Add($btnCerrar)
        [System.Windows.Controls.Grid]::SetColumn($acc, 3); [void]$g.Children.Add($acc)
        $card.Child = $g
        [void]$UI.ListaChr.Children.Add($card)
    }
    if (-not $apps.Count) { [void]$UI.ListaChr.Children.Add((Nuevo-Texto 'No hay apps de este tipo abiertas ahora.' 13.5 '#4ADE80')) }
    [void]$UI.ResumenChr.Children.Add((Nueva-Tarjeta 'APPS' $apps.Count 'abiertas ahora' '#FFFFFF' 190))
    [void]$UI.ResumenChr.Children.Add((Nueva-Tarjeta 'PROCESOS' $totProc 'en total' '#FFFFFF' 190))
    [void]$UI.ResumenChr.Children.Add((Nueva-Tarjeta 'MEMORIA' ("{0:N1} GB" -f ($totRam / 1024)) 'entre todas' '#FFFFFF' 190))
    [void]$UI.ResumenChr.Children.Add((Nueva-Tarjeta 'PROCESADOR' $(if ($midiendo -and -not $totCpu) { 'midiendo...' } else { "{0:N1} %" -f $totCpu }) 'del total' '#FFFFFF' 190))
}
$TimerChr = New-Object System.Windows.Threading.DispatcherTimer
$TimerChr.Interval = [TimeSpan]::FromSeconds(4)
$TimerChr.Add_Tick({ if ($UI.PanApps.Visibility -eq 'Visible') { try { Construir-Chromium } catch { } } })
$UI.NavApps.Add_Checked({ Ejecutar { Construir-Chromium }; $TimerChr.Start() })
$UI.BtnChrRefrescar.Add_Click({ Ejecutar { Construir-Chromium } })
$UI.BtnChrTodas.Add_Click({ Ejecutar { $n = 0; foreach ($k in @($script:ChrIds.Keys)) { $n += Set-EficienciaApp $script:ChrIds[$k] $true }; Log "Modo eficiencia activado en todas ($n procesos)." 'ok'; Construir-Chromium } })
$UI.BtnChrNinguna.Add_Click({ Ejecutar { $n = 0; foreach ($k in @($script:ChrIds.Keys)) { $n += Set-EficienciaApp $script:ChrIds[$k] $false }; Log "Modo eficiencia quitado en todas ($n procesos)." 'ok'; Construir-Chromium } })

# ---------------------------------------------------------------- consejos
function Construir-Tips {
    $UI.ListaTips.Children.Clear()
    $lista = @($script:ConsejosGenerales)
    if ($script:InfoPC) { $lista = @($lista[0]) + @(Get-ConsejoGpu $script:InfoPC.GpuFab) + @($lista | Select-Object -Skip 1) }
    foreach ($c in $lista) { [void]$UI.ListaTips.Children.Add((Tarjeta-Consejo $c.T $c.C $c.Nivel)) }
}

# ---------------------------------------------------------------- buscador
$UI.TxtBuscar.Add_TextChanged({
    $q = $UI.TxtBuscar.Text
    $UI.PhBuscar.Visibility = if ($q) { 'Collapsed' } else { 'Visible' }
    if ($q.Trim() -and -not $UI.NavOpt.IsChecked) { $UI.NavOpt.IsChecked = $true }
    Filtrar-Lista $q
    $UI.PanOpt.ScrollToTop()
})
$UI.TxtBuscar.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Escape') { $UI.TxtBuscar.Text = '' } })

# ---------------------------------------------------------------- arranque
$UI.TxtListaJuego.Text = (@($script:Cfg.modoJuego.eficiencia) + @($script:Cfg.modoJuego.bajarPrioridad)) -join '  ·  '
$UI.TxtVersion.Text = "v$script:Version"
Construir-Lista

$W.Add_ContentRendered({
    Log 'Revisando tu PC (unos segundos)...' 'info'
    Ejecutar { Construir-Inicio; Refrescar-Todo; Construir-Tips; Refrescar-ModoJuego }
    Log 'Listo. Pulsa "Optimizar mi PC" cuando quieras.' 'info'
    if ($Captura) {
        if (-not (Test-Path $Captura)) { New-Item -ItemType Directory $Captura | Out-Null }
        function Guardar-Captura($nombre) {
            Pump; $W.UpdateLayout(); Pump
            $c = $W.Content
            $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap ([int]$c.ActualWidth), ([int]$c.ActualHeight), 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
            $bmp.Render($c)
            $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
            $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
            $fs = [IO.File]::Create((Join-Path $Captura "$nombre.png")); $enc.Save($fs); $fs.Close()
        }
        foreach ($nav in $paneles.Keys) { $UI[$nav].IsChecked = $true; Guardar-Captura $nav }
        $UI.TxtBuscar.Text = 'red'; Guardar-Captura 'Buscar'
        $W.Close()
    }
})
$W.Add_Closing({ $TimerChr.Stop() })
if ($Captura) { $W.WindowStartupLocation = 'Manual'; $W.Left = -5000; $W.Top = 0; $W.ShowInTaskbar = $false }
[void]$W.ShowDialog()
