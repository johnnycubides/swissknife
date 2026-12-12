# SomeWM en Wayland

Configuración de prueba para **SomeWM 1.4.7**, la línea que conserva la interfaz Lua de Awesome. [`rc.lua`](rc.lua) es independiente de [`bash/awesome/rc.lua`](../awesome/rc.lua). Esta prueba no sustituye la sesión Awesome/Xorg ni cambia el archivo `~/.config/awesome/rc.lua`.

## Qué conserva la configuración

| Función | Configuración en SomeWM |
|---|---|
| Atajos y escritorio | Tecla `Super`, nueve espacios de trabajo, distribución de ventanas, reglas, barra y lanzadores de la configuración de Awesome. |
| Lanzadores de diseño | `Super + D` abre Draw.io, `Super + Shift + D` abre KiCad y `Super + Shift + X` abre Xournal++. |
| Terminal | `Super + Enter` abre LXTerminal como aplicación Wayland, sin reutilizar un proceso de la sesión padre. |
| Brillo y energía | `Fn + F5/F6` muestra el brillo resultante. Junto al reloj aparecen el perfil activo, con **Performance** en ámbar, y el porcentaje de batería, con **Charging** mientras se carga. `Super + W` → **Power** permite cambiar el perfil y el límite de carga. |
| Audio y micrófono | Los [atajos multimedia `F1` a `F4`](../awesome/README.md#audio-y-micrófono) controlan la salida y el micrófono predeterminados con `wpctl` y muestran el porcentaje y si están silenciados. |
| Pantallas | `Fn + F7` o `Super + P` abre `wdisplays`; `Super + Shift + P` abre el lanzador de aplicaciones. En una sesión anidada, GNOME puede interceptar el atajo de pantallas y `wdisplays` solo ve las salidas de SomeWM. |
| Panel táctil | Distribución de teclado latinoamericana, toques para clic izquierdo, derecho y central con uno, dos y tres dedos, y desplazamiento natural. SomeWM configura el panel táctil directamente, sin `xinput` ni cambios al mouse externo. |
| Capturas | `Super + Impr Pant` permite elegir una región con `slurp`, capturarla con `grim` y copiarla como PNG con `wl-copy`. |
| Bloqueo y suspensión | En sesión nativa, `swayidle` solicita el bloqueo con `swaylock` tras 5 minutos de inactividad y antes de suspender. SomeWM solicita la suspensión tras 15 minutos de inactividad. El botón de encendido usa la misma política del sistema que Awesome. |

El ajuste `TearFree` de Awesome queda en Xorg y no se ejecuta en SomeWM. La bandeja de Wayland es compatible con aplicaciones que usan StatusNotifierItem; un icono que solo use el protocolo de bandeja de X11 puede no aparecer.

Para reordenar u ocultar los elementos de la derecha de la barra, edita `right_bar_order` al inicio del bloque `Wibar` de [`rc.lua`](rc.lua). Por ejemplo, pon `"battery"` antes de `"power"` para mostrar primero la batería. Recarga con `Super + Ctrl + R` para aplicar el cambio.

## Instalar lo necesario en Debian Forky

Desde la raíz del repositorio:

```bash
bash/somewm/install.sh dependencies
bash/somewm/install.sh build
bash/somewm/install.sh check
```

- **`dependencies`** instala los paquetes mediante APT y requiere `sudo`. La lista exacta está en [`install.sh`](install.sh): Meson, Ninja, compilador C, Lua 5.3 con LGI, cabeceras de `wlroots` 0.20 y sus bibliotecas; también XWayland, LXTerminal, XFCE Terminal, D-Bus, `brightnessctl`, WirePlumber (`wpctl`), `grim`, `slurp`, `wl-clipboard`, `swayidle`, `swaylock` y `wdisplays`. Los lanzadores de Gnote, PCManFM, GoldenDict, navegador y KiCad reutilizan las aplicaciones instaladas. El menú de energía requiere UPower y `power-profiles-daemon`, ya disponibles en este portátil; no instala ni habilita otro gestor.
- **`build`** usa una versión y revisión fijas. Compila con las bibliotecas de Debian e instala el binario y sus recursos en `~/.local/opt/somewm-1.4.7/`, sin `sudo`, sin modificar el `PATH` y sin registrar una nueva sesión en GDM. El directorio temporal de compilación se elimina al terminar. Para usar otro destino, define `SOMEWM_PREFIX` en todos los pasos que usan el binario.
- **`check`** ejecuta el comprobador de SomeWM sobre el archivo del repositorio. Detecta sintaxis y patrones incompatibles sin arrancar el compositor. No sustituye una prueba de la sesión.

## Añadir SomeWM al selector de GDM

Después de compilar, ejecuta desde la raíz del repositorio como el usuario que va a usar SomeWM:

```bash
bash/somewm/install.sh register-session
```

El comando primero verifica el binario y `rc.lua`. Luego usa `sudo` para instalar el lanzador en `/usr/local/bin/swissknife-somewm-session` y la entrada en `/usr/local/share/wayland-sessions/swissknife-somewm.desktop`. El lanzador usa enlaces al binario y a `rc.lua` guardados en `~/.config/somewm/swissknife-gdm/` (o bajo `XDG_CONFIG_HOME`). La opción aparece en el selector de todo el equipo, pero solo arranca para las cuentas donde se haya ejecutado el registro.

Guarda tu trabajo y cierra sesión. En GDM, selecciona tu usuario y elige **SomeWM (Wayland)** en el engranaje antes de iniciar sesión. No es necesario reiniciar el equipo. **Super + Shift + Q** vuelve a GDM, donde puedes seleccionar Awesome, GNOME u otra sesión disponible. Si no aparece la entrada al volver al selector, comprueba que GDM sigue ofreciendo sesiones Wayland y que ambos archivos se instalaron.

Para retirar la opción del selector, elimina únicamente `/usr/local/share/wayland-sessions/swissknife-somewm.desktop` con `sudo`. Esto no desinstala SomeWM ni afecta a otras sesiones.

## Primera prueba, en una ventana dentro de GNOME

Inicia **GNOME sobre Wayland**. Desde una terminal de esa sesión, en la raíz del repositorio, ejecuta:

```bash
bash/somewm/install.sh nested
```

Este modo abre SomeWM dentro de una ventana de GNOME con una sesión D-Bus separada y carga [`rc.lua`](rc.lua) explícitamente. El lanzador no enlaza ni reemplaza ningún `rc.lua` de `~/.config`. Para salir, cierra la ventana desde GNOME o usa `Super + Shift + Q` dentro de SomeWM si GNOME deja pasar el atajo. En este modo SomeWM no inicia `swayidle` ni configura la suspensión automática: GNOME sigue a cargo del bloqueo y la suspensión del equipo.

1. Prueba `Super + Enter`, `Super + 1/2`, `Super + J/K` y `Super + Espacio` para comprobar terminal, espacios y distribuciones.
2. Abre **Power** y confirma que refleja los valores actuales. No hace falta cambiarlos: el brillo, el perfil y el límite de carga son del portátil, no de la ventana de prueba.
3. Prueba una captura de región y pégala en una aplicación abierta dentro de SomeWM. En modo anidado, GNOME puede reservar atajos y sigue gestionando los dispositivos físicos, así que esta prueba no valida por sí sola el ajuste del panel táctil ni todas las teclas `Fn`.
4. Si pruebas KiCad con `Super + Shift + D`, usa una copia de un proyecto y comprueba zoom, desplazamiento, menús y foco. Antes de pasar a una sesión Wayland como escritorio de trabajo, prueba también la presión del lápiz y la pantalla táctil con Xournal++. Conserva **Awesome/Xorg** para trabajo real hasta validar esos flujos. XWayland permite ejecutar aplicaciones X11 dentro de Wayland, pero no equivale a una sesión Xorg.

## Prueba nativa: bloqueo y suspensión

Después de la prueba anidada, puedes iniciar SomeWM desde GDM o desde una consola de texto local. Para usar la consola, cambia con `Ctrl + Alt + F3`, inicia sesión y ejecuta desde la raíz del repositorio:

```bash
bash/somewm/install.sh native
```

El comando `native` inicia una sesión Wayland completa sin pasar por GDM. `Super + Shift + Q` vuelve a la consola. Antes de probar una suspensión en cualquiera de las dos modalidades, comprueba el bloqueo manual con `loginctl lock-session "$XDG_SESSION_ID"` desde una terminal abierta en SomeWM. Debes poder desbloquear con la contraseña de tu cuenta.

### Cambiar el tiempo de bloqueo

En el bloque `Session locking and idle suspension` de [`rc.lua`](rc.lua), cambia `lock_timeout_seconds = 300` por el valor en segundos: `120` para 2 minutos o `600` para 10. Sal y vuelve a iniciar la sesión nativa para aplicar el valor nuevo. Recargar la configuración no reinicia el proceso `swayidle` de esa sesión.

### Suspensión automática por inactividad

SomeWM usa su temporizador de Wayland para solicitar la suspensión tras **15 minutos**, tanto con batería como conectado. Solo lo hace si la sesión sigue activa, el compositor confirma el bloqueo y no hay un inhibidor que lo impida. Este temporizador no requiere `xprintidle`.

En el mismo bloque, ajusta `idle_suspend_minutes` en minutos o ponlo en `nil` para desactivar solo la suspensión por inactividad. Recarga SomeWM con `Super + Ctrl + R` para aplicar ese valor. Guarda tu trabajo antes de probarlo y comprueba que al despertar se pide la contraseña.

### Botón de encendido y tapa

- La pulsación corta comparte la política de `systemd-logind` ya preparada en [Awesome](../awesome/README.md#bloqueo-y-suspensión). Instálala una sola vez siguiendo esos pasos. Confirma que el sistema reporta `suspend` antes de usar el botón como prueba: sin esa política podría apagar el equipo.
- Si la pantalla de inicio de sesión de GNOME (`gdm-greeter`) reserva la tecla, SomeWM solicita la suspensión al soltar el botón, siempre que la política sea `suspend` y `swayidle` esté listo para ejecutar el bloqueo. La solicitud respeta los inhibidores de suspensión. Este atajo solo se registra en la sesión nativa.
- Guarda tu trabajo antes de probar una pulsación corta o cerrar la tapa. Comprueba que SomeWM está bloqueado al despertar. La política de la tapa no cambia; con el portátil en una base o con varias pantallas puede ser distinta.

Referencias: [instalación de SomeWM 1.4](https://somewm.org/docs/1.4/getting-started/installation/), [migración desde Awesome](https://somewm.org/docs/1.4/getting-started/migrating/) y [limitaciones de KiCad en Wayland](https://www.kicad.org/help/known-system-related-issues/#wayland).
