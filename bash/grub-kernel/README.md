# Elegir un kernel de Debian en GRUB

Debian puede conservar varias imágenes del kernel, es decir, varias versiones
del núcleo de Linux. Si una actualización causa un problema de hardware, puedes
arrancar con una versión anterior sin desinstalar la nueva.

## Desde la terminal

Desde la carpeta `bash/grub-kernel/`, donde están este README y el script:

```bash
./grub-kernel.bash
```

Sin argumentos muestra la ayuda, sin leer ni modificar la configuración de GRUB.
No hace falta `sudo` para ver la ayuda.

Lista las entradas normales de Debian y busca la versión que quieres usar:

```bash
sudo ./grub-kernel.bash list
```

`(running)` indica el kernel en uso. Puedes omitir `sudo` si tienes permiso
para leer `/boot/grub/grub.cfg`.

Para **fijar un kernel** como predeterminado en todos los arranques, pasa la
versión exacta que aparece en la lista:

```bash
sudo ./grub-kernel.bash select 7.3.4+deb14-amd64
```

Para **volver al modo automático** y arrancar con la versión más nueva que
Debian tenga instalada, también después de futuras actualizaciones:

```bash
sudo ./grub-kernel.bash latest
```

Para consultar el predeterminado que quedó configurado:

```bash
sudo ./grub-kernel.bash status
```

Ninguno de estos comandos reinicia el equipo ni cambia el kernel en uso. Cuando
reinicies, ejecuta `uname -r` para confirmar la versión que arrancó.

Desde cualquier otra carpeta, sustituye `./grub-kernel.bash` por la ruta
completa al script:

```bash
sudo /ruta/al/repositorio/bash/grub-kernel/grub-kernel.bash list
```

## Qué cambia en GRUB

El script guarda `GRUB_DEFAULT` en un archivo propio,
`/etc/default/grub.d/99-swissknife-kernel.cfg`, sin editar `/etc/default/grub`.
Después genera y verifica el nuevo menú antes de reemplazar
`/boot/grub/grub.cfg`. Estos modos se aplican a las entradas normales que genera
Debian con `/etc/grub.d/10_linux`.

* `select` guarda el identificador estable del kernel, no su posición en el
  menú. Instalar otra versión no cambia el predeterminado. Conserva instalado
  el paquete `linux-image-*` de la versión fijada, incluso al limpiar kernels
  antiguos; el script no modifica los paquetes instalados.
* `latest` guarda `GRUB_DEFAULT=0`. En el menú normal de Debian, la primera
  entrada apunta a la versión más nueva, no al último paquete instalado por
  fecha. Debian actualiza ese menú al instalar o quitar un kernel.

Si quedó pendiente una selección de un solo arranque hecha con `grub-reboot`,
puede tener prioridad una vez sobre este predeterminado.

## Desde el menú de GRUB

Al arrancar, abre **Opciones avanzadas para Debian** y elige la versión que
quieres probar, sin seleccionar la entrada de recuperación. Elegirla desde el
menú no cambia el predeterminado configurado con `select` o `latest`.
