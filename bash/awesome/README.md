# AWESOME WM

## Instalar la configuración

Para preparar una instalación de AwesomeWM en Debian o Ubuntu, ejecuta desde la raíz del repositorio:

```bash
bash/awesome/install.sh all
```

El script instala con APT las dependencias que falten (`brightnessctl`, `wpctl`, `xinput`, `xrandr`, `arandr`, `scrot`, `xclip`, `xss-lock`, `xsecurelock` y `xprintidle`) y enlaza el [`rc.lua`](rc.lua) del repositorio en `~/.config/awesome/rc.lua`. En Debian y Ubuntu, `wpctl` viene en `wireplumber` y `xrandr` en `x11-xserver-utils`. Si defines `XDG_CONFIG_HOME`, se usa esa ruta en lugar de `~/.config`. Si el enlace ya es correcto, se mantiene. El instalador no sobrescribe una configuración existente ni cambia la política del botón de encendido con `all`.

Usa `bash/awesome/install.sh brightnessctl` para instalar solo la herramienta de brillo, o `bash/awesome/install.sh install` para crear solo el enlace. Sin argumentos, el script solo crea el enlace. En distribuciones sin APT, puedes instalar las dependencias con el gestor de paquetes de tu distribución.

El script no instala AwesomeWM ni recarga la sesión. Si AwesomeWM ya está abierto con esta configuración, usa `Super + Ctrl + R` para recargarla después de editarla.

## Redibujado de la pantalla interna

En este Lenovo con AMDGPU, después de un tiempo de uso en Awesome/Xorg, el texto de la terminal puede dejar de actualizarse hasta mover el puntero. Que no ocurra al arrancar no descarta un problema de actualización de pantalla. Con `TearFree` en `auto` se observó el síntoma; al forzar `on` desapareció. El ajuste corrige el síntoma, pero la causa raíz y el disparador aún no están confirmados.

Al iniciar o recargar Awesome, el bloque `Display refresh` de [`rc.lua`](rc.lua) ejecuta:

```bash
xrandr --output eDP --set TearFree on
```

`eDP` es la salida de la pantalla interna en Xorg. El ajuste no modifica GNOME sobre Wayland, ni el kernel, ni la configuración global de Xorg. Si el problema reaparece, comprueba si `TearFree` sigue en `on` antes de cambiar otros ajustes:

```bash
xrandr --props | sed -n '/^eDP connected/,/^[^[:space:]]/p' | grep TearFree
```

Para volver al valor original, pon `tearfree_output = nil` en `rc.lua` y ejecuta `xrandr --output eDP --set TearFree auto` en la sesión actual. Usa el nombre de salida que indique `xrandr` si la pantalla interna no se llama `eDP`.

## Control del brillo

`rc.lua` asocia las teclas `XF86MonBrightnessDown` y `XF86MonBrightnessUp` a `brightnessctl`, que baja o sube el brillo en pasos del 5 %. En este portátil corresponden a `Fn + F5` y `Fn + F6`. Después de cada ajuste, Awesome muestra el porcentaje resultante durante dos segundos. Si pulsas las teclas varias veces seguidas, se actualiza el mismo aviso.

Si los atajos no responden, prueba `brightnessctl set 5%+` desde una terminal sin `sudo` para comprobar que el comando funciona por separado.

### Configurar pantallas

`Fn + F7` y `Super + P` abren **ARandR** para ver las salidas activas y configurar un monitor externo. El Lenovo activa el mismo atajo que `Super + P`; `rc.lua` también admite `XF86Display` para teclados que envían esa señal. El atajo no modifica ninguna salida hasta que apliques un cambio. El lanzador de aplicaciones se abre con `Super + Shift + P`.

## Audio y micrófono

Las funciones multimedia de `F1` a `F4` usan `wpctl` para controlar los dispositivos predeterminados de PipeWire. Usa `Fn` si las teclas están en modo de función normal.

| Tecla multimedia | Acción |
|---|---|
| `F1` | Silenciar o reactivar la salida de audio. |
| `F2` | Bajar el volumen 5 puntos porcentuales. |
| `F3` | Subir el volumen 5 puntos porcentuales, hasta el 100 %. |
| `F4` | Silenciar o reactivar el micrófono. |

Después de cada acción se muestra durante dos segundos el porcentaje real y si la salida o el micrófono está silenciado. Las pulsaciones sucesivas actualizan el mismo aviso, igual que con el brillo.

## Panel táctil

Al iniciar o recargar Awesome, [`rc.lua`](rc.lua) usa `xinput` para habilitar los toques y el desplazamiento natural del panel táctil ELAN en la sesión X11. Con el mapeo del controlador de este equipo, un dedo hace clic izquierdo, dos dedos hacen clic derecho y tres dedos hacen clic central. Al deslizar dos dedos, el contenido sigue el movimiento de los dedos, igual que en GNOME. El ajuste no afecta al mouse externo.

En otro equipo, usa `xinput list --name-only` para consultar el nombre del panel táctil y actualiza `touchpad_name` en `rc.lua`.

## Teclado táctil

Con **Onboard** instalado (`sudo apt install onboard` en Debian), el botón **Keyboard** en la parte derecha de la barra muestra u oculta el teclado táctil. Toca primero el campo donde quieres escribir y después el botón. Onboard flota encima de la aplicación sin quitarle el foco, para que los toques escriban en el campo seleccionado. El botón no depende de la posición de la bisagra.

El botón se usa con la sesión abierta. Para usar el teclado táctil en el diálogo de contraseña, activa [el desbloqueo táctil](#desbloqueo-táctil).

## Zoom táctil en Firefox

`Super + B` abre el navegador configurado en `x-www-browser` con `MOZ_USE_XINPUT2=1`. Cuando ese navegador es Firefox, el ajuste habilita los gestos de la pantalla táctil en X11, incluido el zoom con dos dedos. Si Firefox ya está abierto, ciérralo completamente antes de usar el atajo: la variable se lee al iniciar el proceso. El ajuste solo se aplica a este lanzador de Awesome.

## Lanzadores

- `Super + Enter` abre LXTerminal. Si no está instalado en Debian o Ubuntu, usa `sudo apt install lxterminal`.
- `Super + D` abre Draw.io de escritorio (`drawio`).
- `Super + Shift + D` abre KiCad (`kicad`).
- `Super + Shift + X` abre Xournal++ (`xournalpp`).

## Capturas de pantalla

Pulsa `Super + Impr Pant` y arrastra para seleccionar una región. `scrot` toma la captura y `xclip` la copia al portapapeles como imagen PNG. Pégala con `Ctrl + V` en una aplicación que acepte imágenes. El atajo no guarda la captura en un archivo.

## Energía y carga de la batería

Junto al reloj, la barra muestra el perfil activo: **Power Saver**, **Balanced** o **Performance**. El modo **Performance** aparece resaltado en ámbar. El indicador se actualiza también cuando el perfil cambia fuera de Awesome; no cambia el perfil por sí solo.

Al lado, **Battery** muestra el porcentaje de carga que reporta UPower y añade **Charging** mientras la batería se está cargando. El indicador se actualiza automáticamente.

### Orden de los indicadores de la barra

Edita `right_bar_order` al inicio del bloque `Wibar` de [`rc.lua`](rc.lua). La lista se lee de izquierda a derecha. Por ejemplo, esta variante pone la batería antes del perfil de energía:

```lua
local right_bar_order = { "touch_keyboard", "keyboard_layout", "tray", "battery", "power", "clock", "window_layout" }
```

`touch_keyboard` es el botón de Onboard, `keyboard_layout` la distribución del teclado, `tray` la bandeja, `clock` el reloj y `window_layout` el selector de disposición de ventanas. Quita un nombre para ocultar ese elemento. Recarga con `Super + Ctrl + R` para aplicar el orden.

Abre el menú principal con `Super + W` y selecciona **Power**. En **Power Profile** puedes elegir ahorro, equilibrado o alto rendimiento. En **Battery Charging** puedes activar el modo de conservación de este Lenovo, con un límite cercano al 80 %, o permitir la carga completa. La opción marcada como **active** se consulta al abrir el menú.

El menú usa `power-profiles-daemon` y UPower, los mismos servicios que usa GNOME. No aplica ningún ajuste al iniciar Awesome. El control de carga consulta la batería interna `BAT0` y solo funciona si UPower expone su límite de carga.

### Bloqueo y suspensión

Con `xss-lock` y `xsecurelock` instalados, Awesome bloquea la sesión X11 tras **5 minutos de inactividad** y solicita el bloqueo antes de suspender. El bloqueo no cambia los perfiles de energía.

1. Instala los componentes desde la raíz del repositorio: `bash/awesome/install.sh screen-lock`. Este paso usa `sudo`.
2. Recarga Awesome con `Super + Ctrl + R`. En una terminal abierta en Awesome, ejecuta `xset s activate` y comprueba que aparece el bloqueo y puedes volver a entrar con tu contraseña.
3. Con el bloqueo comprobado, ejecuta `bash/awesome/install.sh power-button`. Este paso instala [`logind-power-button.conf`](logind-power-button.conf) en `/etc/systemd/logind.conf.d/60-awesome-power-button.conf`, recarga `systemd-logind` y verifica que la pulsación corta del botón de encendido tenga la acción `suspend`. Es una política del equipo; GNOME conserva su propia preferencia del botón.
4. Guarda tu trabajo antes de probar la pulsación corta y comprueba que al despertar la sesión sigue bloqueada. Haz la misma prueba con la tapa usando solo la pantalla interna. La política de la tapa y de la pulsación larga no se modifica.

Si la pantalla de inicio de sesión de GNOME (`gdm-greeter`) reserva el botón, `systemd-logind` puede registrar la pulsación sin suspender. En ese caso, Awesome usa `XF86PowerOff` para solicitar la suspensión al soltar el botón, siempre que la política sea `suspend` y el bloqueador de la sesión mantenga su inhibidor de espera para bloquear primero. La solicitud respeta los inhibidores de suspensión del sistema. Cuando GDM no reserva la tecla, la acción queda a cargo de `systemd-logind`.

Para revertir solo la política del botón, retira el archivo `60-awesome-power-button.conf` de `/etc/systemd/logind.conf.d/` y recarga con `sudo systemctl reload systemd-logind.service`.

#### Desbloqueo táctil

XSecureLock no admite un teclado integrado. En Awesome puedes seleccionar **XFCE Screensaver con Onboard** sin cambiar de escritorio ni dejar de usar la contraseña de tu cuenta:

```bash
bash/awesome/install.sh touch-unlock
```

Si faltan dependencias, instala `xfce4-screensaver` y `onboard` con APT. El comando guarda la configuración de XFCE Screensaver para tu usuario y selecciona ese bloqueador para Awesome. Mantiene el bloqueo a los **5 minutos** y antes de suspender. Para aplicar el cambio, **cierra la sesión de Awesome y vuelve a entrar**. Recargar Awesome no sustituye un bloqueador que ya está ejecutándose.

Con el teclado físico a mano, guarda tu trabajo, ejecuta `loginctl lock-session "$XDG_SESSION_ID"` y comprueba que puedes desbloquear solo con la pantalla. Si Onboard no se ve, toca el icono de teclado en el diálogo de contraseña. Después prueba despertar de una suspensión por botón o por tapa. GNOME conserva su propio bloqueador.

Para volver a XSecureLock, escribe `classic` en `${XDG_CONFIG_HOME:-$HOME/.config}/awesome/screen-locker` y vuelve a iniciar sesión en Awesome. Las preferencias de XFCE quedan guardadas, pero Awesome ya no inicia ese bloqueador.

#### Cambiar el tiempo de bloqueo por inactividad

Si usas XFCE Screensaver, ajusta la inactividad en `xfce4-screensaver-preferences` y mantiene activado el bloqueo inmediato al iniciar el protector. Con XSecureLock, cambia `300` por el tiempo deseado en segundos en el bloque `Session locking` de [`rc.lua`](rc.lua):

```lua
awful.spawn({ "xset", "s", "300", "0" }, false)
```

Por ejemplo, usa `120` para 2 minutos, `600` para 10 o `900` para 15. Deja el último `0` sin cambios y recarga con `Super + Ctrl + R`.

Para probar 10 minutos solo en la sesión actual, ejecuta `xset s 600 0` sin editar el archivo. Al recargar Awesome se vuelve a aplicar el valor guardado en `rc.lua`. Este tiempo no cambia la suspensión al cerrar la tapa ni al pulsar el botón de encendido.

#### Suspensión automática por inactividad

Awesome solicita la suspensión tras **15 minutos sin actividad**, tanto con batería como conectado. Comprueba la inactividad cada 15 segundos. Solo suspende si la sesión de Awesome está activa y ya está bloqueada, y si el sistema no tiene un inhibidor que impida la inactividad o la suspensión. No cambia los tiempos de apagado de pantalla, la acción del botón ni la de la tapa.

Con el bloqueo ya configurado, instala el medidor de inactividad de X11 con `bash/awesome/install.sh idle-suspend` desde la raíz del repositorio. El comando usa `sudo` si falta `xprintidle`. Recarga Awesome con `Super + Ctrl + R` y, con tu trabajo guardado, deja el equipo sin usar para comprobar que suspende y pide la contraseña al despertar.

En el bloque `Idle suspension` de [`rc.lua`](rc.lua), ajusta `idle_suspend_minutes` en minutos o ponlo en `nil` para desactivar solo la suspensión por inactividad. Recarga Awesome para aplicar el cambio. Esta política no se aplica a GNOME ni a SomeWM.

## Referencias

[Pagina oficial awesome](https://awesomewm.org)

[Documentacion de arch](https://wiki.archlinux.org/title/awesome)


