# Catálogo de mejoras de Optimizador PC. Cada mejora tiene "Items" (cambios concretos y reversibles).
#  K = tipo: reg (registro) | svc (servicio) | pwr (energía) | nic (tarjeta de red) | run (app de inicio) | hv (hipervisor)
#  V = valor optimizado   D = valor por defecto de Windows ($null = borrar el valor)
#  Rec = entra en "Optimizar mi PC"   NoPortatil = en portátiles no se recomienda (gasta batería)
#  Si una mejora no aplica al PC (servicio o tarjeta que no existe), la app la oculta.

$MM = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
$USB = @{ S = '2a737441-1930-4402-8d77-b2bebba308a3'; A = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226' }
$ASPM = @{ S = '501a4d13-42af-4429-9fd1-a8218c268e20'; A = 'ee12f906-d277-404b-b6da-e5fa1a576df5' }

$script:Categorias = @(
    @{ Id = 'juego';      Nombre = 'Juegos';                   Icono = [char]0xE7FC }
    @{ Id = 'energia';    Nombre = 'Energía';                  Icono = [char]0xE945 }
    @{ Id = 'red';        Nombre = 'Internet y red';           Icono = [char]0xE839 }
    @{ Id = 'servicios';  Nombre = 'Programas en segundo plano'; Icono = [char]0xE912 }
    @{ Id = 'interfaz';   Nombre = 'Windows más rápido';       Icono = [char]0xE7F4 }
    @{ Id = 'privacidad'; Nombre = 'Privacidad';               Icono = [char]0xE72E }
    @{ Id = 'avanzado';   Nombre = 'Avanzado';                 Icono = [char]0xE7EF }
)

$script:Tweaks = @(
    # ---------------------------------------------------------------- JUEGOS
    @{ Id = 'mmcss_resp'; Cat = 'juego'; Impacto = 'Medio'; Rec = $true
       Nombre = 'Más procesador para los juegos'
       Desc = 'Windows reserva el 20 % del procesador para tareas multimedia de fondo. Lo baja al 10 % para que el juego tenga más.'
       Items = @( @{ K = 'reg'; P = $MM; N = 'SystemResponsiveness'; V = 10; T = 'DWord'; D = 20 } ) }

    @{ Id = 'net_throttle'; Cat = 'juego'; Impacto = 'Bajo'; Rec = $true
       Nombre = 'Sin límite de red mientras suena audio'
       Desc = 'Windows frena los paquetes de red cuando reproduces audio (Discord, música). Esto quita ese freno.'
       Items = @( @{ K = 'reg'; P = $MM; N = 'NetworkThrottlingIndex'; V = -1; T = 'DWord'; D = 10 } ) }

    @{ Id = 'games_task'; Cat = 'juego'; Impacto = 'Medio'; Rec = $true
       Nombre = 'Prioridad alta para los juegos'
       Desc = 'Los juegos reciben prioridad alta de procesador y disco en el programador multimedia de Windows.'
       Items = @(
           @{ K = 'reg'; P = "$MM\Tasks\Games"; N = 'GPU Priority'; V = 8; T = 'DWord'; D = 8 }
           @{ K = 'reg'; P = "$MM\Tasks\Games"; N = 'Priority'; V = 6; T = 'DWord'; D = 2 }
           @{ K = 'reg'; P = "$MM\Tasks\Games"; N = 'Scheduling Category'; V = 'High'; T = 'String'; D = 'Medium' }
           @{ K = 'reg'; P = "$MM\Tasks\Games"; N = 'SFIO Priority'; V = 'High'; T = 'String'; D = 'Normal' }
       ) }

    @{ Id = 'gamemode'; Cat = 'juego'; Impacto = 'Bajo'; Rec = $true
       Nombre = 'Modo Juego de Windows activado'
       Desc = 'Mientras juegas, Windows pausa actualizaciones y tareas de mantenimiento.'
       Items = @(
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\GameBar'; N = 'AutoGameModeEnabled'; V = 1; T = 'DWord'; D = $null }
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\GameBar'; N = 'AllowAutoGameMode'; V = 1; T = 'DWord'; D = $null }
       ) }

    @{ Id = 'gamedvr'; Cat = 'juego'; Impacto = 'Medio'; Rec = $true
       Nombre = 'Sin grabación de fondo (Game DVR)'
       Desc = 'Apaga la grabación continua de la Xbox Game Bar, que usa la tarjeta gráfica mientras juegas. Si usas la Game Bar para grabar clips, déjala apagada aquí.'
       Items = @(
           @{ K = 'reg'; P = 'HKCU:\System\GameConfigStore'; N = 'GameDVR_Enabled'; V = 0; T = 'DWord'; D = 1 }
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'; N = 'AppCaptureEnabled'; V = 0; T = 'DWord'; D = $null }
       ) }

    @{ Id = 'mouse_raw'; Cat = 'juego'; Impacto = 'Alto'; Rec = $false; Tag = 'Para gamers'
       Nombre = 'Mouse sin aceleración'
       Desc = 'Quita "Mejorar precisión del puntero": el cursor se mueve según cuánto mueves el mouse, no según qué tan rápido. Ideal para apuntar en juegos; al principio puede sentirse distinto en el escritorio.'
       Items = @(
           @{ K = 'reg'; P = 'HKCU:\Control Panel\Mouse'; N = 'MouseSpeed'; V = '0'; T = 'String'; D = '1' }
           @{ K = 'reg'; P = 'HKCU:\Control Panel\Mouse'; N = 'MouseThreshold1'; V = '0'; T = 'String'; D = '6' }
           @{ K = 'reg'; P = 'HKCU:\Control Panel\Mouse'; N = 'MouseThreshold2'; V = '0'; T = 'String'; D = '10' }
       ) }

    # ---------------------------------------------------------------- ENERGIA
    @{ Id = 'usb_suspend'; Cat = 'energia'; Impacto = 'Medio'; Rec = $true; NoPortatil = $true
       Nombre = 'USB siempre despierto (mouse y teclado)'
       Desc = 'Evita que Windows duerma los puertos USB, lo que puede causar pequeños cortes en mouse, teclado o audífonos.'
       Items = @( @{ K = 'pwr'; S = $USB.S; A = $USB.A; V = 0; D = 1 } ) }

    @{ Id = 'pcie_aspm'; Cat = 'energia'; Impacto = 'Bajo'; Rec = $true; NoPortatil = $true
       Nombre = 'Tarjeta gráfica y SSD sin ahorro de energía'
       Desc = 'La tarjeta gráfica y el disco no entran en modos de bajo consumo que tardan en despertar.'
       Items = @( @{ K = 'pwr'; S = $ASPM.S; A = $ASPM.A; V = 0; D = 1 } ) }

    # ---------------------------------------------------------------- RED
    @{ Id = 'nic_eee'; Cat = 'red'; Impacto = 'Alto'; Rec = $true; NoPortatil = $true
       Nombre = 'Cable de red sin modo de bajo consumo (EEE)'
       Desc = 'El "Ethernet de bajo consumo" apaga partes de la tarjeta entre paquetes y puede causar picos de ping. Se corta internet unos segundos al aplicarlo.'
       Items = @(
           @{ K = 'nic'; N = '*EEE'; V = '0'; D = '1' }
           @{ K = 'nic'; N = 'AdvancedEEE'; V = '0'; D = '0' }
       ) }

    @{ Id = 'nic_green'; Cat = 'red'; Impacto = 'Medio'; Rec = $true; NoPortatil = $true
       Nombre = 'Sin Green Ethernet ni Gigabit Lite'
       Desc = 'Modos de ahorro de algunas tarjetas de red (Realtek) que bajan la potencia o la velocidad del enlace.'
       Items = @(
           @{ K = 'nic'; N = 'EnableGreenEthernet'; V = '0'; D = '1' }
           @{ K = 'nic'; N = 'GigaLite'; V = '0'; D = '1' }
       ) }

    @{ Id = 'nic_power'; Cat = 'red'; Impacto = 'Medio'; Rec = $true; NoPortatil = $true
       Nombre = 'Tarjeta de red sin modo de ahorro'
       Desc = 'Otro modo de ahorro de algunas tarjetas de red que agrega latencia al despertar.'
       Items = @( @{ K = 'nic'; N = 'PowerSavingMode'; V = '0'; D = '1' } ) }

    @{ Id = 'do_p2p'; Cat = 'red'; Impacto = 'Bajo'; Rec = $true
       Nombre = 'Windows Update sin compartir tu internet'
       Desc = 'Windows deja de subir actualizaciones a otros PCs usando tu conexión.'
       Items = @( @{ K = 'reg'; P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; N = 'DODownloadMode'; V = 0; T = 'DWord'; D = $null } ) }

    # ---------------------------------------------------------------- PROGRAMAS EN SEGUNDO PLANO (solo aparecen si están instalados)
    @{ Id = 'svc_gameloop'; Cat = 'servicios'; Impacto = 'Alto'; Rec = $true
       Nombre = 'GameLoop no arranca con Windows'
       Desc = 'El emulador Android GameLoop deja una máquina virtual corriendo siempre. Pasa a manual: se abre cuando abres GameLoop.'
       Items = @( @{ K = 'svc'; N = 'GameLoopService' } ) }

    @{ Id = 'svc_mumu'; Cat = 'servicios'; Impacto = 'Medio'; Rec = $true
       Nombre = 'MuMu Player no arranca con Windows'
       Desc = 'El emulador Android MuMu deja su servicio corriendo siempre. Pasa a manual.'
       Items = @( @{ K = 'svc'; N = 'MuMuPlayerRemoteService' } ) }

    @{ Id = 'svc_bluestacks'; Cat = 'servicios'; Impacto = 'Medio'; Rec = $true
       Nombre = 'BlueStacks no arranca con Windows'
       Desc = 'El servicio de BlueStacks pasa a manual: se abre cuando abres BlueStacks.'
       Items = @( @{ K = 'svc'; N = 'BlueStacksDrv*' }, @{ K = 'svc'; N = 'BstHdAndroidSvc' } ) }

    @{ Id = 'svc_gplay'; Cat = 'servicios'; Impacto = 'Medio'; Rec = $true
       Nombre = 'Google Play Games no arranca con Windows'
       Desc = 'Servicio de Google Play Games para PC. Pasa a manual.'
       Items = @( @{ K = 'svc'; N = 'GooglePlayGamesServices-*' } ) }

    @{ Id = 'svc_razer'; Cat = 'servicios'; Impacto = 'Medio'; Rec = $true
       Nombre = 'Razer Cortex en manual'
       Desc = 'Los "aceleradores de juegos" corren siempre en segundo plano y no mejoran los FPS. Siguen funcionando si los abres.'
       Items = @( @{ K = 'svc'; N = 'CortexLauncherService' }, @{ K = 'svc'; N = 'Razer Game Manager Service 3' } ) }

    @{ Id = 'svc_msi'; Cat = 'servicios'; Impacto = 'Medio'; Rec = $true
       Nombre = 'MSI Center en manual'
       Desc = 'MSI Center es conocido por causar pequeños tirones. Sigue funcionando si lo abres.'
       Items = @( @{ K = 'svc'; N = 'MSI_Center_Service' }, @{ K = 'svc'; N = 'MSI_Case_Service' } ) }

    @{ Id = 'svc_adobe'; Cat = 'servicios'; Impacto = 'Bajo'; Rec = $true
       Nombre = 'Actualizador de Adobe en manual'
       Desc = 'El servicio que busca actualizaciones de Adobe Acrobat corre siempre. Acrobat se sigue actualizando al abrirlo.'
       Items = @( @{ K = 'svc'; N = 'AdobeARMservice' } ) }

    @{ Id = 'svc_wondershare'; Cat = 'servicios'; Impacto = 'Bajo'; Rec = $true
       Nombre = 'Notificaciones de Wondershare en manual'
       Desc = 'Servicio de notificaciones y actualizaciones de Wondershare (Filmora y otros).'
       Items = @( @{ K = 'svc'; N = 'NativePushService' } ) }

    @{ Id = 'run_operagx'; Cat = 'servicios'; Impacto = 'Bajo'; Rec = $true
       Nombre = 'Asistente de Opera GX no arranca con Windows'
       Desc = 'El asistente de Opera GX corre aunque no uses el navegador. Opera GX y tus pestañas siguen igual.'
       Items = @( @{ K = 'run'; H = 'HKCU'; N = 'Opera GX Browser Assistant' } ) }

    # ---------------------------------------------------------------- WINDOWS MAS RAPIDO
    @{ Id = 'menu_delay'; Cat = 'interfaz'; Impacto = 'Medio'; Rec = $true
       Nombre = 'Menús instantáneos'
       Desc = 'Windows espera 400 ms antes de abrir los submenús. Lo baja a 20 ms. Se nota al cerrar sesión o reiniciar.'
       Items = @( @{ K = 'reg'; P = 'HKCU:\Control Panel\Desktop'; N = 'MenuShowDelay'; V = '20'; T = 'String'; D = '400' } ) }

    @{ Id = 'bing'; Cat = 'interfaz'; Impacto = 'Medio'; Rec = $true
       Nombre = 'Búsqueda del menú Inicio sin Bing'
       Desc = 'El menú Inicio busca solo en tu PC: resultados al instante, sin esperar a internet ni mostrar resultados web.'
       Items = @(
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; N = 'BingSearchEnabled'; V = 0; T = 'DWord'; D = $null }
           @{ K = 'reg'; P = 'HKCU:\Software\Policies\Microsoft\Windows\Explorer'; N = 'DisableSearchBoxSuggestions'; V = 1; T = 'DWord'; D = $null }
       ) }

    @{ Id = 'startup_delay'; Cat = 'interfaz'; Impacto = 'Bajo'; Rec = $true
       Nombre = 'Sin espera al abrir apps de inicio'
       Desc = 'Windows retrasa unos segundos las apps que arrancan al encender. Las abre de una vez.'
       Items = @( @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize'; N = 'StartupDelayInMSec'; V = 0; T = 'DWord'; D = $null } ) }

    @{ Id = 'transparency'; Cat = 'interfaz'; Impacto = 'Bajo'; Rec = $false; Tag = 'Cambia el aspecto'
       Nombre = 'Sin transparencias'
       Desc = 'Quita el efecto de vidrio de la barra de tareas y el menú Inicio. Ayuda en PCs con gráficos integrados.'
       Items = @( @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; N = 'EnableTransparency'; V = 0; T = 'DWord'; D = 1 } ) }

    # ---------------------------------------------------------------- PRIVACIDAD
    @{ Id = 'tel_diag'; Cat = 'privacidad'; Impacto = 'Minimo'; Rec = $true; Tag = 'Privacidad'
       Nombre = 'Telemetría de Windows al mínimo'
       Desc = 'Apaga el servicio que envía datos de uso a Microsoft y deja la recolección en el mínimo. Es por privacidad: en rendimiento casi no se nota.'
       Items = @(
           @{ K = 'svc'; N = 'DiagTrack'; Modo = 'Disabled'; D = 'auto' }
           @{ K = 'svc'; N = 'dmwappushservice'; Modo = 'Disabled'; D = 'demand' }
           @{ K = 'reg'; P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'; N = 'AllowTelemetry'; V = 0; T = 'DWord'; D = $null }
       ) }

    @{ Id = 'tel_ads'; Cat = 'privacidad'; Impacto = 'Minimo'; Rec = $true; Tag = 'Privacidad'
       Nombre = 'Sin ID de publicidad'
       Desc = 'Las apps no reciben tu identificador de publicidad y Microsoft no usa tus datos para recomendaciones.'
       Items = @(
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo'; N = 'Enabled'; V = 0; T = 'DWord'; D = 1 }
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy'; N = 'TailoredExperiencesWithDiagnosticDataEnabled'; V = 0; T = 'DWord'; D = 1 }
       ) }

    @{ Id = 'tel_sugerencias'; Cat = 'privacidad'; Impacto = 'Bajo'; Rec = $true; Tag = 'Privacidad'
       Nombre = 'Sin apps instaladas solas ni anuncios en Inicio'
       Desc = 'Evita que Windows instale apps promocionadas por su cuenta y quita consejos y anuncios en Inicio y Configuración.'
       Items = @(
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; N = 'SilentInstalledAppsEnabled'; V = 0; T = 'DWord'; D = 1 }
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; N = 'SystemPaneSuggestionsEnabled'; V = 0; T = 'DWord'; D = 1 }
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; N = 'SubscribedContent-338388Enabled'; V = 0; T = 'DWord'; D = 1 }
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; N = 'SubscribedContent-338389Enabled'; V = 0; T = 'DWord'; D = 1 }
           @{ K = 'reg'; P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; N = 'SubscribedContent-353694Enabled'; V = 0; T = 'DWord'; D = 1 }
       ) }

    @{ Id = 'tel_actividad'; Cat = 'privacidad'; Impacto = 'Minimo'; Rec = $true; Tag = 'Privacidad'
       Nombre = 'Sin historial de actividad'
       Desc = 'Windows deja de registrar y subir qué apps y archivos abres.'
       Items = @(
           @{ K = 'reg'; P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; N = 'PublishUserActivities'; V = 0; T = 'DWord'; D = $null }
           @{ K = 'reg'; P = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; N = 'UploadUserActivities'; V = 0; T = 'DWord'; D = $null }
       ) }

    # ---------------------------------------------------------------- AVANZADO (nunca entra en "Optimizar mi PC")
    @{ Id = 'nic_intmod'; Cat = 'avanzado'; Impacto = 'Bajo'; Rec = $false; Tag = 'Experimental'
       Nombre = 'Red sin moderación de interrupciones'
       Desc = 'Cada paquete de red se procesa al instante: algo menos de latencia a cambio de más uso de procesador. Pruébalo y si notas algo raro, apágalo.'
       Items = @( @{ K = 'nic'; N = '*InterruptModeration'; V = '0'; D = '1' } ) }

    @{ Id = 'hypervisor'; Cat = 'avanzado'; Impacto = 'Bajo'; Rec = $false; Tag = 'Requiere reiniciar'
       Nombre = 'Apagar el hipervisor de Windows'
       Desc = 'Windows corre sobre una capa de virtualización (VBS) que le quita algo de rendimiento al procesador. Apagarlo puede dar algunos FPS. Mientras esté apagado NO funcionan los emuladores Android, WSL, Docker ni la Sandbox de Windows. Se aplica al reiniciar.'
       Confirmar = "Al reiniciar, el hipervisor de Windows quedará apagado.`n`nMientras esté apagado NO funcionarán:`n- Emuladores Android (BlueStacks, GameLoop, MuMu...)`n- WSL y Docker`n- Sandbox de Windows`n`nPara volver a usarlos, apaga este interruptor y reinicia.`n`n¿Continuar?"
       Items = @( @{ K = 'hv' } ) }
)

# ---------------------------------------------------------------- CONSEJOS (manuales, la app no los aplica)
$script:ConsejosGenerales = @(
    @{ T = 'Actualiza los drivers de tu tarjeta gráfica'; Nivel = 'Alto'
       C = 'Los drivers nuevos suelen traer más FPS y arreglos para juegos recientes. Descárgalos siempre de la página oficial del fabricante (abajo te digo cuál según tu tarjeta).' }
    @{ T = 'Activa XMP o EXPO en la BIOS (RAM a su velocidad real)'; Nivel = 'Alto'
       C = "Mucha RAM viene configurada más lenta de lo que puede. En la BIOS (tecla Supr o F2 al encender) busca XMP, A-XMP, DOCP o EXPO y actívalo. Es seguro: es el perfil de fábrica de tu RAM.`nEn Inicio te aviso si tu RAM parece estar lenta." }
    @{ T = 'Activa el Modo Juego antes de jugar'; Nivel = 'Alto'
       C = 'Pone en modo eficiencia al navegador, Steam, WhatsApp y otras apps de fondo sin cerrarlas, para que no le quiten procesador al juego. Al terminar, pulsa "Volver a normal" y todo queda como estaba.' }
    @{ T = 'Instala los juegos en un SSD'; Nivel = 'Alto'
       C = 'Los juegos actuales cargan el mapa mientras juegas: en un disco duro mecánico (HDD) eso produce tirones. Si tienes un SSD, instala ahí los juegos que más usas.' }
    @{ T = 'Juega en pantalla completa y sin V-Sync'; Nivel = 'Medio'
       C = 'La pantalla completa suele dar menos retraso. Apaga la sincronización vertical (V-Sync) en el juego si tu monitor tiene FreeSync o G-Sync, o si buscas la menor latencia.' }
    @{ T = 'La generación de fotogramas suma FPS, pero también retraso'; Nivel = 'Medio'
       C = 'DLSS Frame Generation, FSR Frame Generation o AFMF inventan fotogramas: el contador sube, pero el control responde un poco más tarde. En juegos competitivos es mejor apagarla. El reescalado (DLSS, FSR o XeSS en modo Calidad) sí da FPS reales.' }
    @{ T = 'Deja espacio libre en el disco'; Nivel = 'Medio'
       C = 'Con menos del 10 % libre Windows se pone lento y los juegos dan tirones. Para ver qué ocupa más espacio, usa WizTree o WinDirStat (gratis, desde su página oficial).' }
    @{ T = 'Desconfía de los "optimizadores milagro"'; Nivel = 'Info'
       C = "Limpiadores de RAM, 'timer resolution', Windows modificados (tipo AtlasOS) o scripts que desactivan decenas de servicios no tienen pruebas de dar más FPS y pueden romper Windows o los anti-cheat.`nEsta app solo hace cambios seguros y todos se pueden deshacer." }
)

# Consejo de la gráfica según su fabricante (se agrega en la pestaña Consejos)
function Get-ConsejoGpu($fab) {
    switch ($fab) {
        'NVIDIA' { @{ T = 'Tu tarjeta es NVIDIA'; Nivel = 'Medio'
                    C = "Drivers: app NVIDIA (nvidia.com).`nEn juegos competitivos activa NVIDIA Reflex dentro del juego si está disponible.`nPanel de control de NVIDIA > Administrar configuración 3D: deja 'Modo de baja latencia' en Activado y 'Modo de control de energía' en 'Preferir máximo rendimiento'." } }
        'AMD'    { @{ T = 'Tu tarjeta es AMD Radeon'; Nivel = 'Medio'
                    C = "Drivers: AMD Software Adrenalin (amd.com).`nEn el perfil de cada juego: Radeon Anti-Lag activado; Radeon Super Resolution, Chill y Boost apagados; AFMF apagado en juegos competitivos.`nEn la pestaña Rendimiento > Ajuste, verifica que Smart Access Memory diga Activado." } }
        'Intel'  { @{ T = 'Tu gráfica es Intel'; Nivel = 'Medio'
                    C = "Drivers: Intel Graphics Software / Arc Control (intel.com).`nSi es una gráfica integrada, baja la resolución o usa XeSS/FSR en modo Rendimiento, y activa XMP en la RAM: las gráficas integradas dependen mucho de la velocidad de la memoria." } }
        default  { @{ T = 'Drivers de tu tarjeta gráfica'; Nivel = 'Medio'
                    C = 'Descarga los drivers desde la página oficial del fabricante de tu tarjeta (NVIDIA, AMD o Intel).' } }
    }
}
