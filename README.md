# Optimizador PC

Optimiza Windows 10 y 11 para jugar y trabajar más fluido, con **un solo botón** y **sin riesgo**: cada cambio queda guardado y se puede deshacer.

![Pantalla de inicio](docs/NavInicio.png)

## Descargar y usar (2 minutos)

1. Ve a **[Releases](../../releases/latest)** y descarga **`OptimizadorPC.zip`**.
2. Haz clic derecho en el ZIP → **Extraer todo** → elige una carpeta, por ejemplo el Escritorio.
3. Abre la carpeta y haz doble clic en **`Abrir Optimizador.bat`**.
4. Windows te pedirá permiso de administrador: pulsa **Sí**. La app necesita ese permiso para cambiar ajustes del sistema.
5. Pulsa **Optimizar mi PC**. Listo. Reinicia el PC al terminar.

> **¿Windows dice que el archivo puede ser peligroso?** Pasa porque la app no tiene una firma digital de pago. Es código abierto: puedes leer todo lo que hace en la carpeta `src`. Si aparece "Windows protegió su PC", pulsa **Más información → Ejecutar de todas formas**.

## Qué hace

| Pestaña | Para qué sirve |
|---|---|
| **Inicio** | Detecta tu PC (procesador, gráfica, RAM, disco, si es portátil) y te da recomendaciones. Botones **Optimizar mi PC** y **Deshacer todo**. |
| **Modo Juego** | Antes de jugar, pone en *modo eficiencia* al navegador, Steam, WhatsApp, Spotify y otras apps de fondo **sin cerrarlas**. Al terminar, todo vuelve exactamente como estaba. |
| **Apps en segundo plano** | Muestra cuánta memoria y procesador gasta cada app hecha con Chromium (Discord, WhatsApp, Steam, navegadores), con botones para ponerlas en eficiencia o cerrarlas. |
| **Ajustes avanzados** | Cada mejora con su interruptor y su explicación, y un buscador. Solo muestra las que aplican a tu PC. |
| **Consejos** | Lo que vale la pena hacer a mano: drivers, XMP/EXPO de la RAM, SSD, etc. Se adapta a tu tarjeta gráfica (NVIDIA, AMD o Intel). |

### Las mejoras que aplica "Optimizar mi PC"

- **Juegos:** más procesador y prioridad para los juegos, Modo Juego de Windows, sin grabación de fondo de la Xbox Game Bar.
- **Energía** (solo en PCs de escritorio): USB y tarjeta gráfica sin modos de ahorro que causan cortes.
- **Red:** sin modos de ahorro en la tarjeta de red (picos de ping), y Windows Update sin usar tu internet para otros.
- **Programas en segundo plano:** emuladores y "aceleradores" (GameLoop, BlueStacks, MuMu, Razer Cortex, MSI Center...) dejan de arrancar solos. **Siguen funcionando cuando los abres.** Solo aparecen si los tienes instalados.
- **Windows más rápido:** menús instantáneos y búsqueda del menú Inicio sin Bing.
- **Privacidad:** telemetría al mínimo, sin ID de publicidad, sin apps que se instalan solas.

**En portátiles** la app detecta la batería y no aplica los ajustes de energía y red, porque gastarían batería.

### Lo que NO hace (a propósito)

- No borra archivos ni desinstala programas.
- No desactiva Windows Defender, el Firewall ni las actualizaciones de Windows.
- No toca TPM, Secure Boot ni nada que necesiten los anti-cheat (Valorant, Call of Duty, Fortnite...).
- No usa "trucos" sin pruebas (limpiadores de RAM, *timer resolution*, desactivar decenas de servicios).

## Cómo deshacer

- **Todo:** botón **Deshacer todo** en Inicio.
- **Una sola mejora:** apaga su interruptor en **Ajustes avanzados**.
- **Último recurso:** al optimizar, la app crea antes un **punto de restauración de Windows**.

Los respaldos se guardan en `%LOCALAPPDATA%\OptimizadorPC`, así que no se pierden aunque borres o actualices la carpeta de la app.

## Capturas

| Modo Juego | Apps en segundo plano |
|---|---|
| ![Modo Juego](docs/NavJuego.png) | ![Apps](docs/NavApps.png) |
| **Ajustes avanzados** | **Consejos** |
| ![Ajustes](docs/NavOpt.png) | ![Consejos](docs/NavTips.png) |

## Preguntas frecuentes

**¿Cuántos FPS voy a ganar?** Depende del PC. Las mejoras quitan tirones y tareas de fondo; no convierten un PC básico en uno gamer. Lo que más se nota suele ser: el **Modo Juego**, activar **XMP/EXPO** en la RAM, tener los juegos en un **SSD** y los **drivers** al día. La app te avisa si detecta algo de eso.

**¿Es seguro?** Solo cambia ajustes de Windows documentados, guarda el valor anterior de cada uno y crea un punto de restauración antes de empezar. Aun así, se ofrece "tal cual" (licencia MIT).

**¿Funciona en Windows 10?** Sí. El modo eficiencia de la pestaña Apps funciona mejor en Windows 11.

## Para desarrolladores

Hecho en PowerShell + WPF, sin dependencias: corre en cualquier Windows 10/11.

- `src/catalogo.ps1`: todas las mejoras. Para agregar una, añade una entrada; el motor sabe aplicarla, detectarla y revertirla.
- `src/motor.ps1`: lee el estado, aplica y revierte (registro, servicios, energía, red, apps de inicio, hipervisor). Detecta el PC y genera los avisos.
- `src/chromium.ps1`: detección de apps Chromium y modo eficiencia (EcoQoS).
- `src/App.ps1`: interfaz. `App.ps1 -Captura <carpeta>` guarda imágenes de cada pestaña sin cambiar nada.
- `tools/empaquetar.ps1`: genera `dist/OptimizadorPC.zip` para publicar en Releases.

Los archivos `.ps1` van en **UTF-8 con BOM**, para que PowerShell 5.1 lea bien las tildes.

¿Ideas o problemas? Abre un *issue*. Las contribuciones son bienvenidas.

## Licencia

[MIT](LICENSE)
