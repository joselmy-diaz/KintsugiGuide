#!/bin/sh
# La ventana sin pantalla, con ratón y teclado grabados. No toca ~/.config ni ~/.cache.
#   tests/ui.sh [kintsugictl]      (KEEP=1 deja las capturas)
ctl=${1:-${KINTSUGI:-kintsugictl}}
here=$(cd "$(dirname "$0")/.." && pwd)
OUT=$(mktemp -d "${TMPDIR:-/tmp}/kintsugi-guide-ui.XXXXXX")
click() { printf '%s move %s %s\n%s down %s %s\n%s up %s %s\n' "$1" "$2" "$3" $(($1 + 2)) "$2" "$3" $(($1 + 4)) "$2" "$3"; }

# scene NOMBRE ANCHO APARTADO FOTOGRAMAS "comprobación ($state: lo que se recuerda; $cache)" "entrada"
scene() {
    dir=$OUT/$1; state=$dir/cfg/kintsugi-guide/state.json; cache=$dir/cache/kintsugi-guide
    mkdir -p "$dir/app"; printf '%s\n' "$6" > "$dir/input.txt"
    cp -R "$here/main.pz" "$here/library.pz" "$here/src" "$here/components" "$here/pages" "$here/assets" "$here/sections.json" "$dir/app"
    sed -i "s/width: 1280, height: 800/width: $2, height: 800/" "$dir/app/main.pz"
    # Run usa este: deja escrito que se ejecutó un ejemplo.
    printf '#!/bin/sh\ntouch "%s/ran"\nexec "%s" "$@"\n' "$dir" "$ctl" > "$dir/ctl"; chmod +x "$dir/ctl"
    chmod -R a-w "$dir/app/pages" "$dir/app/assets"   # como instalada: no escribe en lo suyo
    XDG_CONFIG_HOME=$dir/cfg XDG_CACHE_HOME=$dir/cache SDL_VIDEODRIVER=dummy TRAMA_MAX_FPS=60 TRAMA_THREADS=0 TRAMA_FRAMES=$4 \
        KINTSUGI_CLI=$dir/ctl TRAMA_INPUT=$dir/input.txt TRAMA_CAPTURE=$dir/end.png timeout 100 "$ctl" "$dir/app/main.pz" -- $3 > "$dir/log" 2>&1
    code=$?
    if [ $code -eq 0 ] && ! [ -s "$dir/log" ] && eval "$5"; then echo "ok   $1"
    else echo "FAIL $1 (exit $code)"; head -5 "$dir/log"; cat "$state" 2>/dev/null; touch "$OUT/failed"; fi
    chmod -R u+w "$dir/app"
}
scene next 1280 language/welcome 40 'grep -q "\"install\"" "$state"' "$(click 10 1200 775; printf '20 wheel 0 -9000'; click 30 1200 745)" &
scene search 1280 language/welcome 60 'grep -q "\"neural-onnx\"" "$state"' "$(click 10 140 97; printf '20 type netrón metadatos\n35 key Return')" &
scene other_book 1280 language/welcome 40 'grep -q "\"book\":\"trama\"" "$state"' "$(click 10 401 28)" &
scene route_back 1280 language/welcome 60 'grep -q "\"book\":\"language\"" "$state"' "$(click 10 401 28; printf '30 key Alt+Left')" &
scene next_key 1280 trama/colors 30 'grep -q "\"trama\"" "$state" && ! grep -q "\"colors\"" "$state"' "10 key Alt+Down" &
scene narrow_menu 631 trama/colors 60 'grep -q "\"introduction\"" "$state"' "$(click 10 40 28; click 30 100 254)" &
wait
scene previews 1280 trama/documents 20 'ls "$cache"/preview-trama-*.trama > /dev/null' "" &
scene run 1280 language/neural 60 '[ -e "$dir/ran" ]' "$(click 10 1210 256)" &
wait
failed=0; [ -e "$OUT/failed" ] && failed=1
if [ -n "$KEEP" ]; then echo "$OUT"; else rm -r "$OUT"; fi
exit $failed
