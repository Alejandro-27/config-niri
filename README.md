# config-niri

Respaldo funcional de mi configuración de **Niri** y su barra **Waybar**, pensada
para convivir con **Sway** en el mismo equipo sin que una rompa a la otra.

Probado con **niri 26.04** y **Waybar 0.12.0** en Debian 13.

---

## 1. Qué hay en el repo

| Archivo del repo | Se instala en | Para qué sirve |
|---|---|---|
| `niri/config.kdl` | `~/.config/niri/config.kdl` | Configuración completa del compositor: columnas, workspaces, atajos, ratón, animaciones y arranque de la barra |
| `waybar/config-niri` | `~/.config/waybar/config-niri` | Módulos, colores, intervalos y comportamiento de la barra |
| `waybar/style-niri.css` | `~/.config/waybar/style-niri.css` | Apariencia de la barra (glassmorphism, tipografía, sombras) |
| `waybar/scripts/waybar-guard.sh` | `~/.config/waybar/scripts/waybar-guard.sh` | Lanza la barra **solo si no hay otra instancia**: evita barras duplicadas |
| `waybar/scripts/power-menu.sh` | `~/.config/waybar/scripts/power-menu.sh` | Menú de energía (reposo, apagar, reiniciar, salir) para el botón `custom/power` |
| `install.sh` | — | Instalador con respaldos, corrección de rutas y validación |

> Los archivos de Sway (`config.json`, `config.jsonc`, `style.css`) **no** están en
> este repo y este instalador **no los toca**.

---

## 2. Requisitos

### Versiones mínimas

- **niri 26.04** o superior. El `config.kdl` usa el bloque `animations { off }`;
  en versiones anteriores hay que borrarlo (ver *Problemas frecuentes*).
- **Waybar 0.12** o superior. Los módulos `niri/workspaces` y `niri/language`
  necesitan una versión de niri con esa interfaz.
- **Fuentes**: JetBrains Mono (texto), Symbols Nerd Font Mono (iconos de la barra)
  y Noto Color Emoji (nube, avisos). Sin la Nerd Font los iconos salen como
  cuadritos.

### Paquetes (Debian / Ubuntu)

```bash
sudo apt update
sudo apt install \
  niri waybar mako-notifier wofi alacritty \
  pamixer pavucontrol brightnessctl playerctl \
  grim slurp wl-clipboard \
  nm-connection-editor network-manager-applet \
  xdg-desktop-portal xdg-desktop-portal-wlr \
  mate-polkit libglib2.0-bin \
  fonts-jetbrains-mono fonts-noto-color-emoji
```

Opcionales:

| Paquete | Para qué |
|---|---|
| `wlogout` | Menú de energía bonito. Sin él, `power-menu.sh` cae a `wofi` |
| `network-manager-applet` | `nm-applet`: **no** lo uses a la vez que el módulo `network` de la barra (ver problemas frecuentes) |
| `xdg-desktop-portal-wlr` | Compartir pantalla. El compositor lo lanza, pero sin el paquete no hace nada |
| `mate-polkit` | Diálogos de contraseña (instalar cosas, apagar) |

En otras distribuciones los nombres son prácticamente los mismos
(`niri`, `waybar`, `mako`, `wofi`, `alacritty`, `pamixer`, `pavucontrol`,
`brightnessctl`, `playerctl`, `grim`, `slurp`, `wl-clipboard`, `nm-applet`).

### Fuentes Nerd Font

Symbols Nerd Font Mono no suele venir en los repositorios. Descarga el paquete
de [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts/releases), descomprime
los `.ttf` en `~/.local/share/fonts` y ejecuta:

```bash
fc-cache -f
fc-match "Symbols Nerd Font Mono"
```

---

## 3. Instalación

### Opción A — con el instalador (recomendado)

```bash
git clone git@github.com:Alejandro-27/config-niri.git
cd config-niri
./install.sh --dry-run    # ver qué haría, sin tocar nada
./install.sh              # instalar de verdad
```

El instalador, paso a paso:

1. **Comprueba dependencias**: avisa de lo que falta, sin abortar.
2. **Comprueba fuentes** y avisa si falta la Nerd Font.
3. **Copia** los cinco archivos a `~/.config`, y guarda una copia
   `.bak-instalador-<fecha>` de cada cosa que sobrescriba.
4. **Reescribe las rutas**: cambia `/home/alejandro` por tu `$HOME` en el
   `config.kdl`, el `config-niri` y el `style-niri.css`.
5. **Arregla el sensor de temperatura**: el número `hwmon` cambia entre
   máquinas y entre reinicios, así que busca el sensor real y lo corrige.
6. **Valida**: `niri validate` para el `config.kdl`, `python3 -m json.tool`
   para el `config-niri` y `bash -n` para los scripts. Si algo falla, lo dice.
7. **Enmascara `waybar.service`** para que el `graphical-session.target` no
   levante una segunda barra.

Opciones:

| Opción | Qué hace |
|---|---|
| `--dry-run` | Muestra el plan completo sin escribir nada |
| `--force` | Sobrescribe sin preguntar |
| `--no-mask` | No enmascara `waybar.service` |
| `--uninstall` | Devuelve los archivos `.bak-instalador-*` a su sitio |
| `--help` | Ayuda |

Si ya tienes una configuración, **acepta los respaldos**: el instalador nunca
borra nada sin guardar copia.

### Opción B — manual

```bash
mkdir -p ~/.config/niri ~/.config/waybar/scripts

cp niri/config.kdl               ~/.config/niri/
cp waybar/config-niri            ~/.config/waybar/
cp waybar/style-niri.css         ~/.config/waybar/
cp waybar/scripts/*.sh           ~/.config/waybar/scripts/
chmod +x ~/.config/waybar/scripts/*.sh

# rutas absolutas adaptadas a tu usuario
sed -i "s|/home/alejandro|$HOME|g" \
  ~/.config/niri/config.kdl \
  ~/.config/waybar/config-niri \
  ~/.config/waybar/style-niri.css

# validación
niri validate -c ~/.config/niri/config.kdl
python3 -m json.tool ~/.config/waybar/config-niri >/dev/null && echo "JSON OK"

# una sola barra
systemctl --user mask waybar.service
```

### Arrancar la sesión

- En el gestor de inicio de sesión (GDM, SDDM, ly, ...) elige **Niri**;
  el archivo de sesión lo instala el paquete `niri`.
- Para probarlo sin cerrar la sesión actual: `niri-session`.
- Volver atrás: elige Sway (o tu sesión habitual) en el próximo inicio.

---

## 4. Verificación

```bash
pgrep -a waybar         # debe listar UNA sola barra
pgrep -a niri           # el compositor
niri msg outputs        # debe responder
niri msg action load-config-file    # recarga el config sin reiniciar
journalctl --user -f | grep -i waybar   # log de la barra
```

Comprobación de que la barra es la de niri y no la de Sway:

```bash
ps -o args= -C waybar     # debe incluir  ~/.config/waybar/config-niri
```

---

## 5. Atajos principales

**Lanzadores**

| Atajo | Acción |
|---|---|
| `Mod+Return` / `Mod+T` | Terminal (alacritty) |
| `Mod+D` | Lanzar aplicación (wofi) |
| `Mod+Shift+/` | Mostrar la ayuda de atajos de niri |

**Navegación** (columnas en horizontal, ventanas en vertical, como tiling clásico)

| Atajo | Acción |
|---|---|
| `Mod+H` / `Mod+Left` | Columna a la izquierda |
| `Mod+L` / `Mod+Right` | Columna a la derecha |
| `Mod+J` / `Mod+Down` | Ventana de abajo |
| `Mod+K` / `Mod+Up` | Ventana de arriba |
| `Mod+Home` / `Mod+End` | Primera / última columna |
| `Mod+Ctrl+Shift+←↓↑→` (o `HJKL`) | Cambiar de monitor |

**Workspaces**

| Atajo | Acción |
|---|---|
| `Mod+1` … `Mod+9`, `Mod+0` | Ir al workspace 2 … 10 |
| `Mod+Shift+1` … `Mod+Shift+0` | Mover la columna a ese workspace |
| `Mod+Tab` | Workspace anterior |
| `Mod+Page_Up` / `Mod+Page_Down` (o `Mod+I` / `Mod+U`) | Subir / bajar workspace |
| `Mod+Shift+Page_Up` / `Mod+Shift+Page_Down` | Mover la columna de workspace |

**Ventanas**

| Atajo | Acción |
|---|---|
| `Mod+Q` | Cerrar ventana |
| `Mod+v` / `Mod+,` | Consumir la ventana en la columna (agrupar) |
| `Mod+b` | Expulsar la ventana de la columna |
| `Mod+f` | Pantalla completa |
| `Mod+Shift+f` | Maximizar la columna |
| `Mod+Shift+Space` | Ventana flotante |
| `Mod+r` / `Mod+Shift+r` | Ancho de columna predefinido (siguiente / anterior) |
| `Mod+O` | Vista general (overview) |

**Sesión**

| Atajo | Acción |
|---|---|
| `Mod+Shift+E` / `Ctrl+Alt+Delete` | Cerrar sesión de niri |
| `Mod+Shift+C` | Recargar el `config.kdl` sin reiniciar |

**Teclas del teclado**

| Tecla | Acción |
|---|---|
| `XF86AudioRaiseVolume` / `LowerVolume` / `Mute` | Volumen y silencio (pamixer) |
| `XF86AudioMicMute` | Silenciar micrófono |
| `XF86MonBrightnessUp` / `Down` | Brillo (brightnessctl) |
| `XF86AudioPlay` / `Next` / `Prev` | Multimedia (playerctl) |

**Capturas**

| Atajo | Acción |
|---|---|
| `Print` | Pantalla completa al portapapeles (grim + wl-copy) |
| `Mod+Print` | Selección por área al portapapeles |
| `Shift+Print` | Selección por área a `~/Pictures/`, con fecha y hora en el nombre |
| `Ctrl+Print` / `Alt+Print` | Captura nativa de niri (pantalla / ventana) |

---

## 6. La barra

Módulos, de izquierda a derecha:

```
niri/workspaces │ clock │ tray  memory  network  pulseaudio  backlight
battery  temperature  niri/language  custom/power
```

| Módulo | Clic / rueda | Nota |
|---|---|---|
| `niri/workspaces` | — | Sólo muestra los workspaces visibles en el monitor actual |
| `clock` | — | `tooltip-format` con fecha completa; intervalo 60 s |
| `tray` | — | Iconos del área de notificación |
| `memory` | — | Porcentaje de RAM, intervalo 30 s |
| `network` | Abre `nm-connection-editor` (izq. y der.) | Formato wifi con **un solo glifo**, sin barras de señal |
| `pulseaudio` | Clic: mute · Rueda: volumen · Der.: `pavucontrol` | Iconos Nerd Font |
| `backlight` | — | Brillo, intervalo 30 s |
| `battery` | — | Con aviso de carga y de batería baja |
| `temperature` | — | CPU (`coretemp`), con color de aviso a partir de 75 °C y crítico a 90 °C |
| `niri/language` | — | Distribución de teclado activa |
| `custom/power` | Menú de energía | Ejecuta `power-menu.sh` |

**Intervalos** (no es contenido, es frecuencia de sondeo): `clock 60`,
`memory 30`, `network 60`, `backlight 30`, `temperature 60`, `battery 300`.
Cuanto más alto el número, menos veces pregunta Waybar: menos CPU.

**Cómo se lanza la barra.** No es un servicio: la lanza el propio compositor, al
iniciar la sesión, con config y estilo explícitos:

```kdl
spawn-at-startup "<tu $HOME>/.config/waybar/scripts/waybar-guard.sh" \
  "-c" "<tu $HOME>/.config/waybar/config-niri" \
  "-s" "<tu $HOME>/.config/waybar/style-niri.css"
```

El `-c` y el `-s` son importantes: `config-niri` **no** lleva clave `style`, así
que sin ese `-s` la barra se pintaría con el `style.css` de Sway.

---

## 7. Coexistencia con Sway en el mismo equipo

Esto es importante si instalas ambas sesiones:

- **Este repo no trae los archivos de Sway** y el instalador no los modifica.
- **Waybar lee `config.jsonc` antes que `config.json`.** Si alguna vez creas un
  archivo llamado `~/.config/waybar/config` (sin extensión), rompe la barra de
  Sway. No lo hagas.
- **`systemctl --user mask waybar.service` afecta a las dos sesiones** (es del
  usuario, no del compositor). Es lo que evita la barra duplicada, y a cambio
  cada sesión lanza la suya con su propio config mediante el guard.
- **`waybar-guard.sh` es la pieza clave**: `pgrep -x waybar` y, si ya hay una
  instancia, no lanza otra. Por eso conviven bien `config-niri` y
  `config.json` en el mismo `~/.config/waybar/`.
- **`nm-applet` + módulo `network` = dos iconos de red.** Elige uno:
  o dejas `nm-applet` y quitas `network` del config, o al revés.
- Los `spawn` de `config.kdl` usan rutas absolutas; el instalador las reescribe
  a tu `$HOME`. Si editas el config a mano, recuerda mantenerlas.
- El `power-menu.sh` detecta la sesión actual (`NIRI_SOCKET` / `SWAYSOCK`) y
  genera el layout de wlogout con la orden de salida que corresponda.

---

## 8. Ajustes de recursos (ya aplicados en este repo)

Medido en la sesión de niri antes y después:

| Cambio | Ahorro | Motivo |
|---|---|---|
| `swayosd-server` fuera del arranque | **−119 MB** | Ocupa la segunda posición de RAM de la sesión y **ningún atajo lo usaba** |
| `xdg-desktop-portal-gtk` fuera del arranque | **−23 MB** | Backend legacy; para niri el correcto es `xdg-desktop-portal-wlr`, que sigue en su sitio |
| `animations { off }` | CPU/GPU | Desactiva las animaciones de ventanas y cambio de workspace |
| Intervalos de sondeo de Waybar | CPU | Menos lecturas del sistema |

**No aplicado a propósito** (riesgo alto, decides tú):

| Candidato | Ahorro | Por qué no se toca |
|---|---|---|
| Desactivar IBus | ~190 MB | El motor activo es `xkb:latam::spa`, un layout puro que niri gestiona sin ibus, pero desactivarlo puede romper la entrada de métodos en apps GTK y X11 |
| Matar `xdg-desktop-portal-gnome` | ~40 MB | Es el backend de portal que está activo; si `-wlr` no toma el relevo, se pierden compartir pantalla y el selector de archivos |
| Parar `speech-dispatcher` | ~33 MB | Se puede parar: es *socket-activated*, vuelve solo si algo habla. Este repo no lo desactiva al arrancar |

Si los matas a mano, recuerda que el portal y el OSD **vuelven a aparecer en el
próximo inicio** salvo que quites también su línea del `config.kdl`.

---

## 9. Problemas frecuentes

**No aparece la barra**

```bash
pgrep -a waybar                              # ¿ya hay una instancia en marcha?
journalctl --user -f | grep -i waybar       # ver el error
python3 -m json.tool ~/.config/waybar/config-niri    # ¿JSON roto?
```

Si hay una instancia de la **otra** sesión, es normal: el guard impide la
segunda barra.

**Los iconos salen como cuadraditos**

Falta Symbols Nerd Font Mono. `fc-match "Symbols Nerd Font Mono"` y después
`fc-cache -f`.

**El módulo `temperature` se queda vacío**

El número de `hwmon` cambia entre máquinas y entre reinicios. Comprueba:

```bash
ls -d /sys/devices/platform/coretemp.*/hwmon/hwmon*
```

Y corrige `hwmon-path-abs` en `config-niri` con el que exista. El instalador ya
lo hace por ti. (En el equipo donde nació esta configuración apuntaba a
`hwmon7` y el sensor real era `hwmon6`: por eso el módulo salía vacío.)

**Dos iconos de red**

`nm-applet` y el módulo `network` de la barra pintan los dos. Deja sólo uno.

**`niri validate` se queja del bloque `animations`**

Esa versión de niri no conoce ese bloque: bórralo (son 4 líneas) y la config
vuelve a ser válida. El resto de la config no depende de él.

**La barra muestra los datos de Sway (o al revés)**

Comprueba con `ps -o args= -C waybar` qué config está usando. Cada sesión
debe lanzar la suya.

**La barra de niri aparece con el estilo de Sway (plana, sin glassmorphism)**

Falta el `-s` en la línea `spawn-at-startup` del `config.kdl`: la barra recibe el
estilo por línea de comandos, no por el JSON.

**No hay diálogo para pedir contraseña**

Falta `mate-polkit`. Sin él, las acciones de `polkit` no abren ventana.

---

## 10. Personalizar

| Quiero cambiar... | Dónde |
|---|---|
| Colores, transparencia, tipografía de la barra | `waybar/style-niri.css` (variables `--fg`, degradado, sombras) |
| Qué módulos salen y cada cuánto se refrescan | `waybar/config-niri` (`modules-*`, `interval`) |
| Anchos de columna predefinidos (`Mod+r`) | `config.kdl`, bloque de anchos |
| Distribución del teclado | `config.kdl`, bloque `input { keyboard { xkb { ... } } }` |
| Terminal y lanzador | `config.kdl`, bloque `binds` (alacritty / wofi) |
| Botones del ratón | No hay bloque `mouse` en esta versión; añádelo dentro de `config.kdl` siguiendo el manual de niri |
| Menú de energía | `waybar/scripts/power-menu.sh`; genera `~/.config/wlogout/layout` y `style.css` (Catppuccin Mocha). `./power-menu.sh --reset` lo regenera |

---

## 11. Actualizar y deshacer

```bash
cd config-niri
git pull
./install.sh          # vuelve a copiar, respaldando lo actual
./install.sh --uninstall   # devuelve los respaldos anteriores
```

Cada instalación deja `<archivo>.bak-instalador-<AAAAMMDD-HHMMSS>` junto al
archivo, así que siempre puedes volver atrás a mano.

El repo es un **respaldo personal**, no un proyecto con licencia: úsalo como
base y adáptalo a tu equipo.
