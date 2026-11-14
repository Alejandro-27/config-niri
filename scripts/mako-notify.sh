#!/usr/bin/env bash
# Arranca mako anunciando la capacidad x-kde-origin-name.
#
# Chromium (Brave, WhatsApp Web) antepone "origen\n\n" al cuerpo de la
# notificación salvo que el demonio anuncie x-kde-origin-name. Mako 1.10 no
# la anuncia, así que el mensaje queda debajo del origen y se recorta.
#
# Se parchea una copia local del binario (mismo tamaño de string, sin
# recompilar) y se ejecuta esa copia. Si mako ya la anuncia o cambia el
# binario, se arranca el del sistema sin tocar nada.
set -euo pipefail

src="$(command -v mako || echo /usr/bin/mako)"
dst="$HOME/.local/bin/mako"
mkdir -p "${dst%/*}"

if python3 - "$src" "$dst" <<'PY'
import sys

src, dst = sys.argv[1], sys.argv[2]
data = bytearray(open(src, "rb").read())
anchor = b"x-canonical-private-synchronous"
new = b"x-kde-origin-name\x00"

if b"x-kde-origin-name" in data:
    pass
elif anchor in data:
    i = data.index(anchor)
    data[i:i + len(new)] = new
else:
    sys.exit(2)
open(dst, "wb").write(data)
PY
then
    chmod +x "$dst"
    exec "$dst" "$@"
fi

exec "$src" "$@"
