# config-niri

Respaldo funcional de mi configuración de **Niri** y su barra **Waybar** en
Debian 13, sin Sway.

Probado con **niri 26.04** y **Waybar 0.12.0** en Debian 13.

---

## 1. Qué hay en el repo

| Archivo del repo | Se instala en | Para qué sirve |
|---|---|---|
| `niri/config.kdl` | `~/.config/niri/config.kdl` | Configuración completa del compositor: columnas, workspaces, atajos, ratón, animaciones y arranque de la barra |
| `waybar/config-niri` | `~/.config/waybar/config-niri` | Módulos, colores, intervalos y comportamiento de la barra |
| `waybar/style-niri.css` | `~/.config/waybar/style-niri.css` | Apariencia de la barra: huecos transparentes y pastillas sólidas (Nord) |
| `waybar/scripts/waybar-guard.sh` | `~/.config/waybar/scripts/waybar-guard.sh` | Lanza la barra **solo si no hay otra instancia**: evita barras duplicadas |
| `waybar/scripts/power-menu.sh` | `~/.config/waybar/scripts/power-menu.sh` | Menú de energía (bloquear, reposo, apagar, reiniciar, salir) para el botón `custom/power` |
| `gtklock/config.ini` | `~/.config/gtklock/config.ini` | Ajustes del bloqueador: tema, formato de hora/fecha y estilo |
| `gtklock/style.css` | `~/.config/gtklock/style.css` | Estilo tipo GNOME/Nord para `Super+L` |
| `scripts/bloquear-pantalla.sh` | `~/sistema/scripts/bloquear-pantalla.sh` | Bloquea la sesión con `gtklock` |
| `scripts/idle-lock.sh` | `~/sistema/scripts/idle-lock.sh` | `swayidle`: bloqueo por inactividad y apagado de pantalla |
| `scripts/wallpaper.sh` | `~/sistema/scripts/wallpaper.sh` | Fondo de pantalla con `swaybg`, caché preescalada con Lanczos y rotación con `Mod+Shift+W` |
| `scripts/mako-notify.sh` | `~/sistema/scripts/mako-notify.sh` | Arranca `mako` anunciando `x-kde-origin-name`: sin eso, Brave y WhatsApp Web anteponen el origen al cuerpo de la notificación |
| `mako/config` | `~/.config/mako/config` | Estilo Nord, ancho, duración y formato de las notificaciones |
| `wofi/config` | `~/.config/wofi/config` | Lanzador de `Mod+D`: búsqueda difusa y `layer=overlay` para verse sobre ventanas a pantalla completa |
| `wofi/style.css` | `~/.config/wofi/style.css` | Tema Nord del lanzador |
| `install.sh` | — | Instalador completo: paquetes, niri, fuentes, respaldos, rutas y validación |

> `Super+L` bloquea al instante. Tras 5 min de inactividad se bloquea solo; a los
> 6 min se apaga la pantalla y cualquier tecla o movimiento del ratón la enciende,
> sin suspender el equipo.

> Los archivos de Sway (`config.json`, `config.jsonc`, `style.css`) **no** están en
> este repo y este instalador **no los toca**.

---

## 2. Requisitos

### Versiones mínimas

- **niri 26.04** o superior. El `config.kdl` usa el bloque `animations { off }`;
  en versiones anteriores hay que borrarlo (ver *Problemas frecuentes*).
  Debian 13 **no empaqueta niri**: `install.sh` descarga el código oficial de esa
  versión, lo compila con las dependencias vendorizadas y lo instala en
  `/usr/local/bin` junto con la sesión de GDM. La compilación tarda ~30 min y
  sólo se hace la primera vez (o si no está `niri` en el `PATH`).
  - **Waybar 0.12** o superior. El módulo `niri/workspaces` necesita una versión
    de niri con esa interfaz (`niri/language` ya no se usa: ver §6).

- **Fuentes**: JetBrains Mono (texto), Symbols Nerd Font Mono (iconos de la barra)
  y Noto Color Emoji (nube, avisos). Sin la Nerd Font los iconos salen como
  cuadritos.

### Paquetes (Debian / Ubuntu)

```bash
sudo apt update
sudo apt install \
  niri waybar mako-notifier wofi alacritty \
  pamixer pavucontrol brightnessctl playerctl \
  grim slurp wl-clipboard gtklock swayidle \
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
`brightnessctl`, `playerctl`, `grim`, `slurp`, `wl-clipboard`, `gtklock`,
`swayidle`, `nm-applet`).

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

Con un solo `./install.sh` se instala **todo**, no solo los archivos de texto:

1. **Paquetes**: instala por `apt` lo que falte (waybar, wofi, mako, gtklock,
   swayidle, grim, slurp, wf-recorder, wlogout, mate-polkit, portal WLR, etc.).
2. **Niri**: si no está en el `PATH`, descarga el código oficial de la versión
   indicada, compila con dependencias vendorizadas e instala el binario, la
   sesión de GDM (`niri.desktop`, `niri-session`), los servicios de usuario y
   la configuración de portales.
3. **xwayland-satellite**: instala el `.deb` para las aplicaciones X11.
4. **Fuentes**: instala Symbols Nerd Font Mono si falta (JetBrains Mono y Noto
   Color Emoji suelen venir en Debian).
5. **Copia** los archivos a `~/.config` y `~/sistema/scripts`, con respaldo
   `.bak-instalador-<fecha>` de cada cosa que sobrescriba.
6. **Rutas**: cambia `/home/alejandro` por tu `$HOME`.
7. **Monitor**: detecta el conector real (`LVDS-1`, `eDP-1`, `HDMI-A-1`, ...) y
   ajusta `open-on-output` en `config.kdl`.
8. **Sensor de temperatura**: busca el `hwmon` real y deja un enlace estable.
9. **Valida**: `niri validate`, JSON de Waybar y sintaxis de todos los scripts.
10. **Enmascara `waybar.service`** para que no aparezca una barra duplicada.

Para escribir en `/usr` necesita root: usa `sudo` si funciona sin contraseña;
si no y tu usuario está en el grupo `docker`, lo hace desde un contenedor
privilegiado con el filesystem del host montado; si no, te pedirá la contraseña
de `sudo`. Todo lo que ya esté instalado se salta, así que es idempotente.

Opciones:

| Opción | Qué hace |
|---|---|
| `--dry-run` | Muestra el plan completo sin escribir nada |
| `--force` | Sobrescribe sin preguntar |
| `--no-mask` | No enmascara `waybar.service` |
| `--no-deps` | No instala paquetes ni fuentes con apt (solo copia config) |
| `--no-niri` | No compila niri aunque falte |
| `--uninstall` | Devuelve los archivos `.bak-instalador-*` a su sitio |
| `--help` | Ayuda |

Si ya tienes una configuración, **acepta los respaldos**: el instalador nunca
borra nada sin guardar copia. `--uninstall` solo restaura archivos de
configuración: los paquetes y el binario de niri permanecen instalados.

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
| `Mod+r` / `Mod+Shift+Comma` | Ancho de columna predefinido (siguiente / anterior) |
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

**Grabaciones** (requiere `sudo apt install wf-recorder`)

| Atajo | Acción |
|---|---|
| `Mod+Shift+R` | **Grabar** la zona que selecciones con el ratón |
| `Mod+Shift+V` | **Grabar** la pantalla completa |
| (los mismos) | Si ya hay una grabación en curso, **la detienen** y finalizan el fichero |

El comportamiento es de un solo atajo: si no hay nada grabando, arranca; si ya
hay, para. No hace falta acordarse de dos teclas distintas.

`Mod+Shift+R` estaba ocupado por "cambiar a la anchura de columna anterior", que
ahora vive en `Mod+Shift+Comma` (antes no hacía nada).

Los vídeos van a `~/Vídeos/capturas/` con la fecha y la hora en el nombre
(`2026-09-28_23-25-37.mp4`). Se avisa por notificación al empezar y al guardar.
Detalles:

- Se graba **con el sonido que suena por los altavoces/auriculares, nunca con
  el micrófono** (ver más abajo el porqué; es una trampa de `wf-recorder`). Si
  no se puede capturar ese audio, avisa y sigue grabando **solo vídeo**.
- Al detenerlo se envía `SIGINT`, no `SIGKILL`: el mp4 queda bien cerrado. Con
  `SIGKILL` el fichero sale corrupto. `wf-recorder` además **ignora `SIGTERM`**,
  así que `timeout` no lo para.
- Al empezar la grabación por zona sale un aviso: la selección con el ratón
  puede pasar desapercibida y parecer que el atajo no hace nada. Tienes
  `SCREENREC_SEL_TIMEOUT` segundos (60 por defecto) para elegirla; si se
  agota, te avisa en vez de fallar en silencio.
- Ajustes por variable de entorno, si quieres cambiarlos sin tocar el script:
  `SCREENREC_DIR`, `SCREENREC_AUDIO` (0 = sin audio), `SCREENREC_AUDIO_DEVICE`,
  `SCREENREC_FPS`, `SCREENREC_CODEC`.
- Detenerlo a mano también vale: `pkill -INT -x wf-recorder`.

### La trampa del micrófono

`wf-recorder --audio` a secas **no graba lo que se oye: graba el micrófono**,
porque se queda con la fuente de entrada por defecto (aquí, el micro de los
auriculares H390). Para escuchar el sonido de la pantalla hay que darle el
*monitor* de la salida, que es un dispositivo distinto:

```bash
# lo que suena por los altavoces (esto es lo que quieres)
alsa_output.usb-Logitech_USB_Headset-00.analog-stereo.monitor
# lo que escucha el micro (esto NO)
alsa_input.usb-Logitech_USB_Headset-00.mono-fallback
```

Y lo peor: si le pasas un nombre que **no existe**, `wf-recorder` escribe
"Using PulseAudio device: ..." en el log y **graba igual**, pero con la fuente
por defecto. O sea, un simple error de dedo te abre el micro sin avisar.

Por eso el script nunca usa `--audio` a secas:

1. Detecta el monitor de la salida por defecto (`wpctl`, o `pactl` si lo hay).
2. Le pasa `--audio=<ese monitor>` explícitamente.
3. Si no encuentra ninguno, graba con `--no-audio` y te avisa, en vez de
   grabarte sin querer.

Comprobado con `pw-top` mientras sonaba un tono por los auriculares: el nodo del
grabador se pone activo y los tres micrófonos se quedan inactivos.

**Si tienes un micro interno o externo y quieres aún menos riesgo**, arranca las
grabaciones sin sonido con `SCREENREC_AUDIO=0`, o fija tú la fuente exacta:

```bash
SCREENREC_AUDIO_DEVICE=alsa_output.usb-Logitech_USB_Headset-00.analog-stereo.monitor \
  ~/.config/waybar/scripts/screenrecord.sh full
```

**Si no graba nada, mira esto primero.** Con niri, `wf-recorder` falla de tres
formas que parecen la misma y no lo son (las tres están resueltas en el script,
pero si lo editas no las pierdas de vista):

| Síntoma | Causa |
|---|---|
| `Failed to find the given codec` | El códec no se llama `h264`, sino **`libx264`** (los códecs de ffmpeg se llaman por su nombre interno) |
| Se queda **atascado** sin hacer nada | El fichero se pasa con **`-f`**, no con `--file-name` (esa opción no existe). Sin ella cae a `recording.mkv` y espera un "Overwrite? Y/n" que nunca llega |
| `selected region 0,0 0x0` y ningún fichero | Falta **`--no-damage`**. Por defecto wf-recorder solo pide fotogramas cuando la pantalla "cambia", y con niri nunca le llega el primero |

Y para ver la consola del grabador: `wf-recorder -l --no-damage -f /tmp/x.mp4 -c libx264`.

---

## 6. La barra

Módulos, de izquierda a derecha:

```
niri/workspaces │ clock │ tray  memory  network  pulseaudio  backlight
battery  temperature  custom/power
```

| Módulo | Clic / rueda | Nota |
|---|---|---|
| `niri/workspaces` | — | Sólo muestra los workspaces visibles en el monitor actual |
| `clock` | — | `tooltip-format` con fecha completa; intervalo 60 s |
| `tray` | — | Iconos del área de notificación |
| `memory` | — | Porcentaje de RAM, intervalo 30 s |
| `network` | Abre `nm-connection-editor` (izq. y der.) | Formato wifi con **un solo glifo**, sin barras de señal. Es el **único** icono de red: el `config.kdl` cierra `nm-applet` al arrancar (ver §8) |
| `pulseaudio` | Clic: mute · Rueda: volumen · Der.: `pavucontrol` | Iconos Nerd Font |
| `backlight` | — | Brillo, intervalo 30 s |
| `battery` | — | Con aviso de carga y de batería baja |
| `temperature` | — | CPU (`coretemp`), con color de aviso a partir de 75 °C y crítico a 90 °C |
| `custom/power` | Menú de energía | Ejecuta `power-menu.sh` |

No está `niri/language` (indicador de distribución): se quitó para no repetir
en la barra lo que ya indica el sistema. La distribución activa se cambia con
`Mod+Ctrl+Space`, y la de inicio está en `input { keyboard { xkb { ... } } }`.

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
- **`nm-applet` no se quita del sistema, pero en niri se cierra solo.** El
  autostart de `/etc/xdg/autostart/nm-applet.desktop` lo lanza en cualquier
  sesión y pinta un segundo icono de red; como la barra de niri ya tiene su
  módulo `network` (con el símbolo de wifi), el `config.kdl` hace
  `pkill -x nm-applet` al arrancar. **En Sway no se toca**: ahí `nm-applet`
  sigue vivo, y su barra (`config.json`) también trae `network`.
- Los `spawn` de `config.kdl` usan rutas absolutas; el instalador las reescribe
  a tu `$HOME`. Si editas el config a mano, recuerda mantenerlas.
- El `power-menu.sh` detecta la sesión actual (`NIRI_SOCKET` / `SWAYSOCK`) y
  genera el layout de wlogout con la orden de salida que corresponda.

---

## 8. Ajustes de recursos

Todo esto va **en el `config.kdl`**, así que una instalación nueva lo reproduce
solo. Medido en la sesión de niri (8 núcleos):

| Cambio | Ahorro | Motivo |
|---|---|---|
| `swayosd-server` fuera del arranque | **−119 MB** | Ocupaba la segunda posición de RAM de la sesión y **ningún atajo lo usaba** |
| `ibus-ui-gtk3` cerrado al arrancar | **−78 MB** | Es el panel de métodos de entrada de **GNOME**. En niri no sirve para nada |
| `ibus-x11` y el daemon, reiniciados | **−132 MB** | IBus se accumulates hasta 160 MB; con el layout `xkb` puro de niri, restarting baja a ~28 MB |
| IBus desactivado del todo (`im-config -n none`) | **−7 procesos** | Solo tenía el motor `simple` (passthrough): el layout `latam` es XKB, no lo necesita. Además deja de arrancar Xwayland (~87 MB) al reloguear, porque su único cliente era `ibus-x11` |
| Backend `xdg-desktop-portal-gnome` enmascarado | **−40 MB** | Ver §9: en niri su compartir pantalla no funciona |
| `xdg-desktop-portal-gtk` | −23 MB | Backend legacy; el de gtk se deja sólo si lo necesitas para selectores GTK |
| `nm-applet` cerrado al arrancar | **−31 MB** | El icono de red ya lo pone el módulo `network` |
| `animations { off }` | CPU/GPU | Sin animaciones de ventanas ni de cambio de workspace |
| Intervalos de sondeo de Waybar | CPU | `clock 60`, `memory 30`, `network 60`, `backlight 30`, `temperature 60`, `battery 300` |

**Total: unos −400 MB y −3 procesos por sesión de niri** (de ~4086 MB / 58
procesos a ~3708 MB / 55 procesos, con Firefox y el navegador abierto).

Todo está **limitado a la sesión de niri**, salvo el enmascarado de
`waybar.service` (§7), que es del usuario:

- El cierre de `nm-applet` e `ibus-ui-gtk3` es un `pkill` en el arranque de
  niri: en Sway siguen vivos.
- El enmascarado del portal es `--runtime`: **no escribe nada en disco**, así
  que al entrar en Sway el backend de GNOME vuelve a estar disponible.

**Cómo revertir cada cosa en caliente**

```bash
# portal de GNOME: ojo, 'unmask' a secas NO basta, hay que quitar el enlace de /run
rm -f /run/user/$UID/systemd/user/xdg-desktop-portal-gnome.service
systemctl --user daemon-reload
pkill -f xdg-desktop-portal-gnome        # si ya estaba corriendo

pkill -x nm-applet        # icono de red duplicado
im-config -n ibus         # volver a tener IBus al iniciar sesión
ibus-daemon -drx          # y levantarlo ya, sin cerrar sesión
```

**Lo que queda sin tocar a propósito:**

| Candidato | Ahorro | Por qué no |
|---|---|---|
| Parar `speech-dispatcher` | ~33 MB | Es *socket-activated*: vuelve solo si algo necesita voz. No molesta en reposo |
| Bajar el `scale` de 1.25 a 1.0 | GPU | Ahorra muy poco (no es RAM) y agranda todo lo que ves. No compensa |
| Quitar `xwayland` | −85 MB | Firefox y otras apps X11 lo necesitan |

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

El sensor de CPU no tiene ruta fija: `/sys/devices/platform/coretemp.0/hwmon/`
lleva un número (**hwmon6**, **hwmon7**…) que **cambia en cada arranque** y
según la máquina. Por eso el `config.kdl` no pone un número, sino que crea un
enlace con nombre estable:

```bash
ls -l ~/.config/waybar/coretemp          # a qué sensor apunta ahora
cat ~/.config/waybar/coretemp/temp1_input   # debe dar un número
```

Ese enlace lo crea el `config.kdl` al arrancar y el instalador al instalar
(sección 5). Si aun así sale vacío, el equipo no tiene sensor `coretemp`:

```bash
ls -d /sys/devices/platform/coretemp.*/hwmon/hwmon*
```

**Dos iconos de red**

`nm-applet` y el módulo `network` de la barra pintan los dos. En niri el
`config.kdl` ya cierra `nm-applet` al arrancar (§8), así que sólo debería verse
el del símbolo de wifi. Si aparecen los dos:

```bash
pgrep -a nm-applet          # si está vivo, el pkill del config no corrió
pkill -x nm-applet
```

**Compartir pantalla no funciona (monitor o proyector)**

Es el problema más importante de esta configuración, y la causa es siempre la
misma: **el portal debe usar el backend `wlr`**. El de GNOME arranca también,
pero su pantalla compartida llama a una API de GNOME Shell que en niri no
existe, así que falla.

```bash
# qué backend está vivo (debe aparecer wlr y NO gnome)
pgrep -af xdg-desktop-portal

# el portal principal debe anunciar el interfaz de captura
gdbus call --session --dest org.freedesktop.portal.Desktop \
  --object-path /org/freedesktop/portal/desktop \
  --method org.freedesktop.DBus.Properties.Get org.freedesktop.portal.ScreenCast version
```

Si aparece `xdg-desktop-portal-gnome`, el enmascarado no se aplicó:

```bash
systemctl --user mask --runtime xdg-desktop-portal-gnome.service
pkill -f xdg-desktop-portal-gnome     # el mask no mata lo que ya está corriendo
```

**`Mod+D` abre el lanzador pero no se ve, o no encuentra aplicaciones**

Son dos causas distintas, y las dos están resueltas en el repo:

- **`XDG_DATA_DIRS` sin definir**: `niri-session` no la exporta, así que `wofi`
  no ve `/usr/share/applications` y la lista sale vacía. El `config.kdl` la
  fija en `environment { XDG_DATA_DIRS "/usr/share" }`.
- **Ventana a pantalla completa**: niri pinta la ventana por encima de la capa
  `top`, que es donde `wofi` se coloca por defecto. El proceso arranca sin
  error, simplemente queda tapado. Por eso `wofi/config` lleva
  `layer=overlay`.

Comprobación:

```bash
niri msg layers | grep -A3 wofi      # debe aparecer en "Overlay layer"
```

**La notificación de WhatsApp Web (o de Brave) sale con el origen encima**

Chromium antepone `web.whatsapp.com` y una línea en blanco al cuerpo salvo que
el demonio de notificaciones anuncie el hint `x-kde-origin-name`, y `mako` 1.10
no lo anuncia. `scripts/mako-notify.sh` arranca una copia parcheada del binario
(mismo tamaño de cadena, sin recompilar) y cae al `mako` del sistema si el
parche ya no aplica. Ojo: **Brave y WhatsApp Web cachean esa capacidad al
arrancar**, hay que reiniciarlos después del cambio.

**El teclado no escribe en alguna app**

Se desactivó IBus del todo para ahorrar memoria (§8): `im-config -n none` en
`~/.xinputrc`. El layout `latam` es XKB y no depende de él. Para volver a
tenerlo:

```bash
im-config -n ibus      # persistente, aplica al siguiente inicio de sesión
ibus-daemon -drx       # y levantarlo ya, sin cerrar sesión
ibus engine            # debe responder, p. ej. xkb:latam::spa
```

La distribución se cambia con `Mod+Ctrl+Space` y la de arranque está en
`input { keyboard { xkb { layout "latam,us" } } }`.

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
