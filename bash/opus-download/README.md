# Instalación

Desde esta carpeta, ejecuta la instalación completa en Debian/Ubuntu:

```bash
bash install-work-tools.bash all
```

Ejecuta la receta con tu usuario normal, no con `sudo bash`. Solo los comandos
de `apt` solicitan permisos mediante `sudo`.

La instalación incluye:

| Dependencia | Método y destino |
| --- | --- |
| `ffmpeg` | `apt`, sistema |
| `python3`, `python3-venv` | `apt`, sistema |
| Node.js y npm | Reutiliza los disponibles en el `PATH`, incluidos los de nvm. Si falta alguno, instala `nodejs` y `npm` con `apt`. |
| Deno | `npm install --global --prefix "$HOME/.local" deno`, fuera de `work` |
| `yt-dlp`, `spotdl` | `pip`, dentro de `work` |

Los scripts seleccionan Node.js con `--js-runtimes node`. Se conserva la
instalación de Deno del README original, aunque estos comandos no lo utilizan.
Si quieres invocar Deno directamente, incluye `"$HOME/.local/bin"` en tu `PATH`.

También puedes ejecutar cada etapa por separado:

```bash
bash install-work-tools.bash dependencies
bash install-work-tools.bash deno
bash install-work-tools.bash install
```

La receta reutiliza el entorno `"$HOME/gitPackages/venv/work"` si existe.
Si no existe, lo crea con `/usr/bin/python3 -m venv`, sin usar Conda.
Después instala o actualiza `yt-dlp` y `spotdl` dentro de ese entorno.
Si el directorio existe pero no contiene un entorno válido, se detiene sin
sobrescribirlo. No recrea ni migra entornos existentes.

Opcionalmente, puedes indicar otra ruta:

```bash
WORK_ENV="$HOME/gitPackages/venv/otro" bash install-work-tools.bash all
```

Los dos scripts activan el entorno automáticamente y lo desactivan al salir,
también si la descarga falla. Ejecútalos como comandos, no con `source`, para
mantener intacto el entorno de tu terminal:

```bash
bash yt-opus.bash "URL"
bash spotdl-opus.bash "URL"
```

Opcionalmente, crea los enlaces en `/usr/local/bin/` con la receta existente,
también desde esta carpeta:

```bash
bash download-opus-tools-install.bash
```

La activación automática también funciona al ejecutar los enlaces.
Ambos scripts aceptan la variable `WORK_ENV` si instalaste en otra ruta.
