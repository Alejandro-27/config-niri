#!/usr/bin/env bash
# ============================================================
# install.sh — instala la configuración de Niri y su barra Waybar
# ---------------------------------------------------------------
# Qué hace:
#   1. Copia los archivos del repo a sus rutas definitivas en ~/.config y ~/sistema/scripts
#   2. Guarda una copia .bak-instalador-<fecha> de lo que sobrescribe
#   3. Reescribe las rutas absolutas /home/alejandro por tu $HOME
#   4. Arregla el sensor de temperatura (ruta de hwmon válida en tu máquina)
#   5. Valida config.kdl (niri validate) y el JSON de la barra
#   6. Enmascara waybar.service para que no salga una barra duplicada
#
# No toca NADA de Sway: ~/.config/waybar/config.json, config.jsonc y
# style.css se quedan como estén.
#
# Uso:
#   ./install.sh                instala (pregunta si encuentra archivos)
#   ./install.sh --dry-run      muestra qué haría, sin tocar nada
#   ./install.sh --force        no pregunta, instala igualmente
#   ./install.sh --no-mask      no enmascara waybar.service
#   ./install.sh --uninstall    devuelve los .bak-instalador-*
# ============================================================
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="${HOME:?no se pudo leer \$HOME}"
XDG="${XDG_CONFIG_HOME:-$HOME_DIR/.config}"
ORIG_HOME="/home/alejandro"     # usuario del equipo donde nació esta config
TS="$(date +%Y%m%d-%H%M%S)"

FORCE=0; DRY=0; MASK=1; UNINSTALL=0
BACKUPS=()

# ---------- salida ----------
say()  { printf '  %s\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }
fail() { printf '  \033[31m✗\033[0m %s\n' "$*" >&2; }
titulo() { printf '\n\033[1m%s\033[0m\n' "$*"; }

uso() { sed -n '2,20p' "$0" | sed 's/^#\{1,\} \{0,1\}//'; exit 0; }

for arg in "$@"; do
  case "$arg" in
    -n|--dry-run) DRY=1 ;;
    -f|--force)   FORCE=1 ;;
    --no-mask)    MASK=0 ;;
    --uninstall)  UNINSTALL=1 ;;
    -h|--help)    uso ;;
    *) fail "opción desconocida: $arg  (usa --help)"; exit 2 ;;
  esac
done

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
  "scripts/mako-notify.sh|$HOME_DIR/sistema/scripts/mako-notify.sh|1"
  "mako/config|$XDG/mako/config|0"
  "wofi/config|$XDG/wofi/config|0"
  "wofi/style.css|$XDG/wofi/style.css|0"
)
# archivos de texto donde hay rutas absolutas que hay que reescribir
TEXTO=("$XDG/niri/config.kdl" "$XDG/waybar/config-niri" "$XDG/waybar/style-niri.css" "$XDG/gtklock/config.ini" "$HOME_DIR/sistema/scripts/bloquear-pantalla.sh" "$HOME_DIR/sistema/scripts/idle-lock.sh")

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
  say "Si habías enmascarado la barra:  systemctl --user unmask waybar.service"
  exit 0
fi

# ============================================================
titulo "Instalador de config-niri"
say "repo    : $REPO_DIR"
say "destino : $XDG"
if [ "$DRY" = 1 ]; then say "MODO SIMULACIÓN: no se escribirá nada"; fi

# ---------- 1. dependencias ----------
titulo "1. Dependencias"
for prog in niri waybar wofi alacritty pamixer pavucontrol brightnessctl playerctl mako gtklock swayidle; do
  if command -v "$prog" >/dev/null 2>&1; then
    ok "$prog"
  else
    warn "$prog no está instalado"
  fi
done
if command -v nm-applet >/dev/null 2>&1; then
  ok "nm-applet"
  warn "nm-applet se autostarta y pinta un segundo icono de red. El config.kdl de niri lo cierra al arrancar; en Sway sigue vivo"
else
  warn "nm-applet no está: no hay icono de red duplicado"
fi
for extra in "nm-connection-editor|clic en red para abrir conexiones" \
             "grim|captura de pantalla (Print)" \
             "slurp|captura por área" \
             "wl-copy|enviar la captura al portapapeles" \
             "wf-recorder|grabar la pantalla (Mod+Shift+Print)" \
             "zenity|avisos al grabar (si no, no hay OSD de inicio/fin)" \
             "wlogout|menú de energía del botón custom/power"; do
  prog="${extra%%|*}"; para="${extra#*|}"
  if command -v "$prog" >/dev/null 2>&1; then ok "$prog"; else warn "$prog no está ($para)"; fi
done
if [ -x /usr/libexec/xdg-desktop-portal-wlr ]; then
  ok "xdg-desktop-portal-wlr (compartir pantalla)"
else
  warn "xdg-desktop-portal-wlr no está (el arranque de niri lo lanza de todos modos)"
fi
if [ -x /usr/libexec/polkit-mate-authentication-agent-1 ]; then
  ok "polkit-mate-authentication-agent-1 (diálogos de contraseña)"
else
  warn "mate-polkit no está: faltarán los diálogos de contraseña"
fi

# ---------- 2. fuentes ----------
titulo "2. Fuentes"
for fuente in "JetBrains Mono" "Symbols Nerd Font Mono" "Noto Color Emoji"; do
  corto="$(printf '%s' "$fuente" | cut -d' ' -f1)"
  if fc-match "$fuente" 2>/dev/null | grep -qi "$corto"; then
    ok "$fuente"
  else
    warn "\"$fuente\" no instalada — iconos Nerd Font de la barra saldrán como cuadros"
  fi
done

# ---------- 3. copia ----------
titulo "3. Instalando archivos"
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

# ---------- 4. rutas absolutas ----------
titulo "4. Rutas absolutas"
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

# ---------- 5. sensor de temperatura ----------
# El config.kdl crea un enlace de nombre fijo (~/.config/waybar/coretemp) al
# sensor real en cada arranque, porque el número de hwmon cambia entre booting.
# Aquí sólo se deja el enlace ya apuntando al sensor de hoy, para que la barra
# muestre temperatura desde el primer momento y no espere al siguiente login.
titulo "5. Sensor de temperatura (hwmon)"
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
  # por si la config ven�� de una versión antigua con la ruta /sys ... hardcodeada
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

# ---------- 6. permisos ----------
titulo "6. Permisos"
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

# ---------- 7. validación ----------
titulo "7. Validando"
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
for s in "$XDG/waybar/scripts/waybar-guard.sh" "$XDG/waybar/scripts/power-menu.sh" "$XDG/waybar/scripts/screenrecord.sh" "$HOME_DIR/sistema/scripts/bloquear-pantalla.sh" "$HOME_DIR/sistema/scripts/idle-lock.sh" "$HOME_DIR/sistema/scripts/mako-notify.sh"; do
  [ -f "$s" ] || continue
  if [ "$DRY" = 1 ]; then
    say "(simulado) bash -n $s"
  elif bash -n "$s" 2>/dev/null; then
    ok "sintaxis OK: $(basename "$s")"
  else
    fail "error de sintaxis en $s"
  fi
done

# ---------- 8. barra duplicada ----------
titulo "8. Evitar una segunda barra"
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
