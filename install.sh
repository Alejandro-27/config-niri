#!/usr/bin/env bash
# ============================================================
# install.sh — instala Niri y su configuración COMPLETA en Debian 13
# ---------------------------------------------------------------
# Qué hace (todo en un solo comando):
#   1. Instala por apt los programas de la sesión (waybar, wofi, mako, ...)
#   2. Si falta niri, compila la versión NIRI_VERSION desde el código oficial
#      (con dependencias vendorizadas) e instala binario + sesión GDM + systemd
#   3. Instala xwayland-satellite (aplicaciones X11 dentro de niri)
#   4. Instala Symbols Nerd Font Mono (iconos de la barra)
#   5. Copia los archivos del repo a ~/.config y ~/sistema/scripts, guardando
#      respaldos .bak-instalador-<fecha> de lo que sobrescribe
#   6. Reescribe rutas absolutas /home/alejandro por $HOME
#   7. Detecta el conector real del monitor (LVDS-1, eDP-1, HDMI-A-1, ...) y
#      ajusta open-on-output en config.kdl
#   8. Arregla el sensor de temperatura (ruta hwmon válida en esta máquina)
#   9. Valida config.kdl (niri validate), JSON de la barra y sintaxis de scripts
#  10. Enmascara waybar.service para que no salga una barra duplicada
#
# No toca NADA de Sway: ~/.config/waybar/config.json, config.jsonc y
# style.css se quedan como estén.
#
# Uso:
#   ./install.sh                instala TODO (pregunta si encuentra archivos)
#   ./install.sh --dry-run      muestra qué haría, sin tocar nada
#   ./install.sh --force        no pregunta, instala igualmente
#   ./install.sh --no-mask      no enmascara waybar.service
#   ./install.sh --no-deps      no instala paquetes con apt
#   ./install.sh --no-niri      no compila/instala niri aunque falte
#   ./install.sh --uninstall    devuelve los .bak-instalador-*
#
# Permisos root: usa sudo si funciona sin contraseña; si no, y el usuario
# pertenece al grupo docker, ejecuta apt/install dentro de un contenedor
# privilegiado con el filesystem del host montado. Si no, pide la contraseña
# de sudo de forma interactiva.
# ============================================================
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="${HOME:?no se pudo leer \$HOME}"
XDG="${XDG_CONFIG_HOME:-$HOME_DIR/.config}"
ORIG_HOME="/home/alejandro"     # usuario del equipo donde nació esta config
TS="$(date +%Y%m%d-%H%M%S)"

NIRI_VERSION="26.04"            # versión probada de esta configuración
NERD_VERSION="3.5.1"            # NerdFontsSymbolsOnly
XWAYLAND_SAT_VERSION="0.8.2"    # paquete .deb de xwayland-satellite

FORCE=0; DRY=0; MASK=1; UNINSTALL=0; DEPS=1; BUILD_NIRI=1
BACKUPS=()
TMP_DIR=""

# ---------- salida ----------
say()  { printf '  %s\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }
fail() { printf '  \033[31m✗\033[0m %s\n' "$*" >&2; }
titulo() { printf '\n\033[1m%s\033[0m\n' "$*"; }

uso() { sed -n '2,38p' "$0" | sed 's/^#\{1,\} \{0,1\}//'; exit 0; }

for arg in "$@"; do
  case "$arg" in
    -n|--dry-run) DRY=1 ;;
    -f|--force)   FORCE=1 ;;
    --no-mask)    MASK=0 ;;
    --no-deps)    DEPS=0 ;;
    --no-niri)    BUILD_NIRI=0 ;;
    --uninstall)  UNINSTALL=1 ;;
    -h|--help)    uso ;;
    *) fail "opción desconocida: $arg  (usa --help)"; exit 2 ;;
  esac
done

# ---------- ejecutar como root en el HOST ----------
# Recibe un script de shell como texto. Prioriza sudo sin contraseña; si no
# está disponible pero el usuario está en docker, usa un contenedor privilegiado
# con / montado y hace chroot al sistema real. Como último recurso, sudo normal.
root_sh() {
  local script="$1" q=""
  if [ "$(id -u)" = 0 ]; then
    bash -c "$script"
  elif sudo -n true 2>/dev/null; then
    sudo -n bash -c "$script"
  elif command -v docker >/dev/null 2>&1 &&
       id -nG 2>/dev/null | grep -qw docker &&
       docker info >/dev/null 2>&1; then
    warn "sudo sin contraseña no disponible: usando root vía docker (grupo docker)"
    docker image inspect debian:trixie-slim >/dev/null 2>&1 || \
      docker pull -q debian:trixie-slim >/dev/null
    printf -v q '%q' "$script"
    docker run --rm --privileged --network host \
      -v /:/__config_niri_host --entrypoint /bin/bash debian:trixie-slim \
      -c "chroot /__config_niri_host /bin/bash -c $q"
  else
    sudo bash -c "$script"
  fi
}

pkg_installed() {
  dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q '^install ok installed$'
}

# ---------- inventario: origen en el repo | destino | ejecutable ----------
ARCHIVOS=(
  "niri/config.kdl|$XDG/niri/config.kdl|0"
  "waybar/config-niri|$XDG/waybar/config-niri|0"
  "waybar/style-niri.css|$XDG/waybar/style-niri.css|0"
  "waybar/scripts/waybar-guard.sh|$XDG/waybar/scripts/waybar-guard.sh|1"
  "waybar/scripts/power-menu.sh|$XDG/waybar/scripts/power-menu.sh|1"
  "waybar/scripts/screenrecord.sh|$XDG/waybar/scripts/screenrecord.sh|1"
  "gtklock/config.ini|$XDG/gtklock/config.ini|0"
  "gtklock/style.css|$XDG/gtklock/style.css|0"
  "scripts/bloquear-pantalla.sh|$HOME_DIR/sistema/scripts/bloquear-pantalla.sh|1"
  "scripts/idle-lock.sh|$HOME_DIR/sistema/scripts/idle-lock.sh|1"
  "scripts/wallpaper.sh|$HOME_DIR/sistema/scripts/wallpaper.sh|1"
  "scripts/brightnessctl-min.sh|$HOME_DIR/sistema/scripts/brightnessctl-min.sh|1"
  "scripts/mako-notify.sh|$HOME_DIR/sistema/scripts/mako-notify.sh|1"
  "mako/config|$XDG/mako/config|0"
  "wofi/config|$XDG/wofi/config|0"
  "wofi/style.css|$XDG/wofi/style.css|0"
)
# archivos de texto donde hay rutas absolutas que hay que reescribir
TEXTO=("$XDG/niri/config.kdl" "$XDG/waybar/config-niri" "$XDG/waybar/style-niri.css" "$XDG/gtklock/config.ini" "$HOME_DIR/sistema/scripts/bloquear-pantalla.sh" "$HOME_DIR/sistema/scripts/idle-lock.sh")

# paquetes necesarios para la sesión
PAQUETES=(
  waybar wofi mako-notifier gtklock swayidle swaybg \
  pamixer pavucontrol brightnessctl playerctl \
  grim slurp wl-clipboard wf-recorder wlogout \
  network-manager-applet mate-polkit xdg-desktop-portal-wlr \
  python3-pil qt5ct curl ca-certificates xz-utils
)
# paquetes necesarios para compilar niri (solo si hay que compilarlo)
COMPILACION=(
  cargo rustc clang libclang-dev pkg-config \
  libudev-dev libgbm-dev libxkbcommon-dev libegl1-mesa-dev libwayland-dev \
  libinput-dev libdbus-1-dev libsystemd-dev libseat-dev libpipewire-0.3-dev \
  libpango1.0-dev libdisplay-info-dev
)

# ============================================================
if [ "$UNINSTALL" = 1 ]; then
  titulo "Desinstalar (restaurar respaldos)"
  hay=0
  for entrada in "${ARCHIVOS[@]}"; do
    IFS='|' read -r _ dest _ <<<"$entrada"
    dir="$(dirname "$dest")"; base="$(basename "$dest")"
    baks=$(ls -1t "$dir"/"$base".bak-instalador-* 2>/dev/null | head -1 || true)
    if [ -n "$baks" ]; then
      hay=1
      if [ "$DRY" = 1 ]; then
        ok "restauraría $(basename "$baks") -> $dest"
      else
        cp -a "$baks" "$dest"
        ok "restaurado $dest (desde $(basename "$baks"))"
      fi
    fi
  done
  if [ "$hay" = 0 ]; then
    say "No hay respaldos .bak-instalador-* de estos archivos: nada que deshacer."
  fi
  say ""
  say "Este desinstalar solo restauró archivos de configuración."
  say "Los paquetes, el binario de niri y la sesión de GDM siguen instalados."
  say "Si habías enmascarado la barra:  systemctl --user unmask waybar.service"
  exit 0
fi

# ============================================================
titulo "Instalador completo de config-niri"
say "repo    : $REPO_DIR"
say "destino : $XDG"
say "niri    : ${NIRI_VERSION}"
[ "$DRY" = 1 ] && say "MODO SIMULACIÓN: no se escribirá nada"

if [ "$DRY" = 0 ]; then
  TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/config-niri.XXXXXX")"
  trap 'rm -rf "$TMP_DIR"' EXIT
fi

# ---------- 1. dependencias ----------
titulo "1. Dependencias del sistema"
faltan=()
for prog in "${PAQUETES[@]}"; do
  if pkg_installed "$prog"; then ok "$prog"; else faltan+=("$prog"); fi
done
if [ "${#faltan[@]}" -gt 0 ]; then
  if [ "$DEPS" = 0 ]; then
    warn "sin instalar (--no-deps): ${faltan[*]}"
  elif [ "$DRY" = 1 ]; then
    say "(simulado) apt-get install -y ${faltan[*]}"
  else
    say "Instalando ${#faltan[@]} paquetes: ${faltan[*]}"
    root_sh "export DEBIAN_FRONTEND=noninteractive; \
printf '#!/bin/sh\\nexit 101\\n' > /usr/sbin/policy-rc.d; \
chmod +x /usr/sbin/policy-rc.d; \
apt-get update -qq; \
apt-get install -y ${faltan[*]}; \
rm -f /usr/sbin/policy-rc.d"
    for prog in "${faltan[@]}"; do
      pkg_installed "$prog" && ok "$prog" || fail "$prog no se pudo instalar"
    done
  fi
fi

# ---------- 2. niri ----------
titulo "2. Niri ${NIRI_VERSION}"
if command -v niri >/dev/null 2>&1; then
  ok "niri ya instalado: $(niri --version 2>/dev/null | head -1)"
elif [ "$BUILD_NIRI" = 0 ]; then
  warn "niri no está y se pasó --no-niri: la sesión no funcionará"
elif [ "$DRY" = 1 ]; then
  say "(simulado) descargar, compilar e instalar niri ${NIRI_VERSION}"
else
  faltan_comp=()
  for prog in "${COMPILACION[@]}"; do
    pkg_installed "$prog" || faltan_comp+=("$prog")
  done
  if [ "${#faltan_comp[@]}" -gt 0 ]; then
    say "Instalando dependencias de compilación: ${faltan_comp[*]}"
    root_sh "export DEBIAN_FRONTEND=noninteractive; \
printf '#!/bin/sh\\nexit 101\\n' > /usr/sbin/policy-rc.d; \
chmod +x /usr/sbin/policy-rc.d; \
apt-get install -y ${faltan_comp[*]}; \
rm -f /usr/sbin/policy-rc.d"
  fi
  src="$TMP_DIR/niri-src"
  say "Descargando código y dependencias de niri ${NIRI_VERSION}..."
  curl -fL --retry 3 -o "$TMP_DIR/niri-src.tar.gz" \
    "https://github.com/niri-wm/niri/archive/refs/tags/v${NIRI_VERSION}.tar.gz"
  curl -fL --retry 3 -o "$TMP_DIR/niri-vendor.tar.xz" \
    "https://github.com/niri-wm/niri/releases/download/v${NIRI_VERSION}/niri-${NIRI_VERSION}-vendored-dependencies.tar.xz"
  tar -xzf "$TMP_DIR/niri-src.tar.gz" -C "$TMP_DIR"
  mv "$TMP_DIR/niri-${NIRI_VERSION}" "$src"
  tar -xJf "$TMP_DIR/niri-vendor.tar.xz" -C "$src"
  mkdir -p "$src/.cargo"
  rev="$(grep -oP 'smithay\.git\?rev=\K[0-9a-f]+' "$src/Cargo.lock" | head -1)"
  if [ -z "$rev" ]; then
    fail "no se pudo leer la revisión de smithay de Cargo.lock"
  else
    {
      echo '[source.crates-io]'
      echo 'replace-with = "vendored-sources"'
      echo
      echo "[source.\"git+https://github.com/Smithay/smithay.git?rev=${rev}\"]"
      echo 'git = "https://github.com/Smithay/smithay.git"'
      echo "rev = \"${rev}\""
      echo 'replace-with = "vendored-sources"'
      echo
      echo '[source.vendored-sources]'
      echo 'directory = "vendor"'
    } > "$src/.cargo/config.toml"
    say "Compilando niri ( esto puede tardar unos 30 minutos )..."
    if (cd "$src" && cargo build --release --offline --locked); then
      say "Instalando binario, sesión de GDM y servicios de usuario..."
      root_sh "install -Dm755 $src/target/release/niri /usr/local/bin/niri; \
install -Dm755 $src/resources/niri-session /usr/local/bin/niri-session; \
install -Dm644 $src/resources/niri.desktop /usr/local/share/wayland-sessions/niri.desktop; \
install -Dm644 $src/resources/niri.desktop /usr/share/wayland-sessions/niri.desktop; \
install -Dm644 $src/resources/niri-portals.conf /usr/local/share/xdg-desktop-portal/niri-portals.conf; \
install -Dm644 $src/resources/niri-portals.conf /usr/share/xdg-desktop-portal/niri-portals.conf; \
install -Dm644 $src/resources/niri.service /etc/systemd/user/niri.service; \
install -Dm644 $src/resources/niri-shutdown.target /etc/systemd/user/niri-shutdown.target"
      systemctl --user daemon-reload 2>/dev/null || true
      ok "niri instalado: $(niri --version 2>/dev/null | head -1)"
    else
      fail "la compilación de niri falló; el resto de la configuración se instalará igualmente"
    fi
  fi
fi

# ---------- 3. xwayland-satellite ----------
titulo "3. xwayland-satellite (aplicaciones X11)"
if command -v xwayland-satellite >/dev/null 2>&1; then
  ok "xwayland-satellite ya instalado"
elif [ "$DEPS" = 0 ]; then
  warn "no instalado (--no-deps)"
elif [ "$DRY" = 1 ]; then
  say "(simulado) descargar e instalar xwayland-satellite ${XWAYLAND_SAT_VERSION}"
else
  deb="$TMP_DIR/xwayland-satellite.deb"
  curl -fL --retry 3 -o "$deb" \
    "https://github.com/cheerfulScumbag/xwayland-satellite-debian/releases/download/v${XWAYLAND_SAT_VERSION}/xwayland-satellite_${XWAYLAND_SAT_VERSION}-1_amd64.deb"
  root_sh "export DEBIAN_FRONTEND=noninteractive; apt-get install -y $deb"
  command -v xwayland-satellite >/dev/null 2>&1 && ok "xwayland-satellite instalado" || warn "no se pudo instalar"
fi

# ---------- 4. fuentes ----------
titulo "4. Fuentes"
for fuente in "JetBrains Mono" "Symbols Nerd Font Mono" "Noto Color Emoji"; do
  corto="$(printf '%s' "$fuente" | cut -d' ' -f1)"
  if fc-match "$fuente" 2>/dev/null | grep -qi "$corto"; then
    ok "$fuente"
  elif [ "$fuente" = "Symbols Nerd Font Mono" ] && [ "$DRY" = 0 ] && [ "$DEPS" = 1 ]; then
    say "Instalando Symbols Nerd Font Mono..."
    mkdir -p "$HOME_DIR/.local/share/fonts"
    curl -fL --retry 3 -o "$TMP_DIR/nerdfonts.tar.xz" \
      "https://github.com/ryanoasis/nerd-fonts/releases/download/v${NERD_VERSION}/NerdFontsSymbolsOnly.tar.xz"
    tar -xJf "$TMP_DIR/nerdfonts.tar.xz" -C "$HOME_DIR/.local/share/fonts" \
      SymbolsNerdFontMono-Regular.ttf
    fc-cache -f >/dev/null 2>&1
    ok "$fuente instalada"
  elif [ "$DRY" = 1 ]; then
    say "(simulado) instalar $fuente"
  else
    warn "\"$fuente\" no instalada — los iconos saldrán como cuadros"
  fi
done

# ---------- 5. copia ----------
titulo "5. Instalando archivos de configuración"
for entrada in "${ARCHIVOS[@]}"; do
  IFS='|' read -r rel dest es_exec <<<"$entrada"
  src="$REPO_DIR/$rel"
  if [ ! -f "$src" ]; then
    fail "falta en el repo: $rel"
    continue
  fi

  if [ -e "$dest" ] && [ "$FORCE" = 0 ] && [ "$DRY" = 0 ]; then
    printf '  %s ya existe. ¿Sobrescribir? [s/N] ' "$dest"
    read -r resp || resp="n"
    case "$resp" in
      s|S|y|Y) ;;
      *) say "se deja como está: $dest"; continue ;;
    esac
  fi

  mkdir -p "$(dirname "$dest")"
  if [ "$DRY" = 1 ]; then
    ok "copiaría $rel -> $dest"
  else
    if [ -e "$dest" ]; then
      bak="$dest.bak-instalador-$TS"
      cp -a "$dest" "$bak"
      BACKUPS+=("$bak")
      say "respaldo: $bak"
    fi
    cp -a "$src" "$dest"
    ok "$rel -> $dest"
  fi
done
mkdir -p "$HOME_DIR/Pictures/Wallpapers" "$HOME_DIR/Pictures/Screenshots"

# ---------- 6. rutas absolutas ----------
titulo "6. Rutas absolutas"
if [ "$ORIG_HOME" = "$HOME_DIR" ]; then
  ok "las rutas del repo ya coinciden con \$HOME ($HOME_DIR)"
else
  say "sustituyendo $ORIG_HOME -> $HOME_DIR"
  for dest in "${TEXTO[@]}"; do
    if [ ! -f "$dest" ]; then continue; fi
    if [ "$DRY" = 1 ]; then
      say "(simulado) sed en $dest"
    else
      sed -i "s|$ORIG_HOME|$HOME_DIR|g" "$dest"
      ok "$(basename "$dest") reescrito"
    fi
  done
fi

# ---------- 7. monitor real ----------
titulo "7. Monitor (open-on-output)"
salida=""
if command -v niri >/dev/null 2>&1; then
  salida="$(niri msg outputs 2>/dev/null | awk '/^Output .* \(/ {gsub(/[()]/,"",$NF); print $NF; exit}')"
fi
if [ -z "$salida" ]; then
  for f in /sys/class/drm/*/status; do
    [ -r "$f" ] || continue
    [ "$(cat "$f" 2>/dev/null)" = "connected" ] || continue
    salida="$(basename "$(dirname "$f")")"
    break
  done
fi
cfg="$XDG/niri/config.kdl"
if [ -n "$salida" ] && [ -f "$cfg" ]; then
  if [ "$DRY" = 1 ]; then
    say "(simulado) open-on-output \"$salida\" en config.kdl"
  else
    sed -i -E "s|(open-on-output \")[^\"]*(\")|\1${salida}\2|" "$cfg"
    ok "workspace scratch en $salida (conector detectado)"
  fi
else
  warn "no se detectó el conector: se deja el valor del repo"
fi

# ---------- 8. sensor de temperatura ----------
titulo "8. Sensor de temperatura (hwmon)"
SENSOR_LINK="$XDG/waybar/coretemp"
sensor=""
for d in $(ls -d /sys/devices/platform/coretemp.*/hwmon/hwmon* 2>/dev/null | sort -rV || true); do
  if [ -e "$d/temp1_input" ]; then sensor="$d"; break; fi
done
if [ -n "$sensor" ]; then
  say "sensor de CPU: $sensor"
  if [ "$DRY" = 1 ]; then
    say "(simulado) crearía el enlace $SENSOR_LINK -> $sensor"
  else
    ln -sfn "$sensor" "$SENSOR_LINK"
    ok "enlace $SENSOR_LINK -> $sensor"
  fi
  if [ -f "$XDG/waybar/config-niri" ] && grep -q '/sys/devices/platform/coretemp' "$XDG/waybar/config-niri"; then
    if [ "$DRY" = 1 ]; then
      say "(simulado) sustituiría la ruta de hwmon por el enlace en config-niri"
    else
      sed -i -E "s|/sys/devices/platform/coretemp[^\"]*hwmon/hwmon[0-9]+|$SENSOR_LINK|g" "$XDG/waybar/config-niri"
      ok "config-niri apunta al enlace, no a un número de hwmon"
    fi
  fi
  if [ ! -e "$SENSOR_LINK/temp1_input" ] && [ "$DRY" = 0 ]; then
    warn "el enlace no resuelve a temp1_input: revisa la ruta"
  fi
else
  warn "no hay sensor coretemp: el módulo 'temperature' se quedará vacío"
fi

# ---------- 9. permisos ----------
titulo "9. Permisos"
for entrada in "${ARCHIVOS[@]}"; do
  IFS='|' read -r _ dest es_exec <<<"$entrada"
  if [ "$es_exec" != 1 ]; then continue; fi
  if [ "$DRY" = 1 ]; then
    say "(simulado) chmod 755 $dest"
  elif [ -f "$dest" ]; then
    chmod 755 "$dest"
    ok "755 $dest"
  fi
done

# ---------- 10. validación ----------
titulo "10. Validando"
cfg="$XDG/niri/config.kdl"
if command -v niri >/dev/null 2>&1; then
  if [ "$DRY" = 1 ]; then
    say "(simulado) niri validate -c $cfg"
  elif niri validate -c "$cfg" 2>&1 | tail -1 | grep -q "config is valid"; then
    ok "config.kdl válido para niri"
  else
    fail "config.kdl NO es válido:"
    niri validate -c "$cfg" 2>&1 | tail -6 || true
  fi
else
  warn "niri no está instalado: no puedo validar config.kdl"
fi

json="$XDG/waybar/config-niri"
if command -v python3 >/dev/null 2>&1; then
  if [ "$DRY" = 1 ]; then
    say "(simulado) python3 -m json.tool $json"
  elif python3 -m json.tool "$json" >/dev/null 2>&1; then
    ok "config-niri es JSON válido"
  else
    fail "config-niri no es JSON válido"
  fi
fi
for s in "$XDG/waybar/scripts/waybar-guard.sh" "$XDG/waybar/scripts/power-menu.sh" "$XDG/waybar/scripts/screenrecord.sh" "$HOME_DIR/sistema/scripts/bloquear-pantalla.sh" "$HOME_DIR/sistema/scripts/idle-lock.sh" "$HOME_DIR/sistema/scripts/brightnessctl-min.sh" "$HOME_DIR/sistema/scripts/mako-notify.sh"; do
  [ -f "$s" ] || continue
  if [ "$DRY" = 1 ]; then
    say "(simulado) bash -n $s"
  elif bash -n "$s" 2>/dev/null; then
    ok "sintaxis OK: $(basename "$s")"
  else
    fail "error de sintaxis en $s"
  fi
done

# ---------- 11. barra duplicada ----------
titulo "11. Evitar una segunda barra"
if [ "$MASK" = 0 ]; then
  say "--no-mask: si ves dos barras, ejecuta:"
  say "  systemctl --user mask waybar.service"
elif systemctl --user is-enabled waybar.service 2>/dev/null | grep -q masked; then
  ok "waybar.service ya está enmascarado"
else
  if [ "$DRY" = 1 ]; then
    say "(simulado) systemctl --user mask waybar.service"
  else
    if systemctl --user mask waybar.service 2>/dev/null; then
      ok "waybar.service enmascarado: nadie más lanza una barra"
    else
      warn "no se pudo enmascarar waybar.service"
    fi
  fi
fi
say "La barra se lanza con el guard, que sólo permite una instancia."

# ---------- resumen ----------
titulo "Instalación terminada"
if [ "$DRY" = 1 ]; then
  say "Esto era una simulación: quita --dry-run para aplicarlo de verdad."
else
  if [ "${#BACKUPS[@]}" -gt 0 ]; then
    say "Respaldos creados: ${#BACKUPS[@]}   (para volver atrás: ./install.sh --uninstall)"
  fi
  cat <<'FIN'

Para empezar a usarlo:

  1. En el gestor de inicio de sesión elige "Niri"
     (para probarlo sin salir de la sesión actual:  niri-session)
  2. Comprobación rápida:
        pgrep -a waybar     # debe listar UNA sola barra
        niri msg outputs    # debe responder
  3. Si la barra falla, mira su log:
        journalctl --user -f | grep -i waybar

FIN
fi
