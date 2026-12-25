#!/bin/sh
# Las páginas: cada una es un .trama válido, sections.json y pages/LIBRO/
# tienen los mismos apartados, la guía abre cada página sin errores, y los
# ejemplos funcionan: los de código imprimen lo que dice la página y los de
# ventana se abren. No toca ~/.config ni ~/.cache.
#   tests/pages.sh [kintsugictl]
set -u
ctl=${1:-${KINTSUGI:-kintsugictl}}
GUIDE=$(cd "$(dirname "$0")/.." && pwd)
fallos=0
mal() { printf '  MAL  %s\n' "$1"; fallos=$((fallos + 1)); }

JOBS=4   # páginas y ejemplos a la vez, cada proceso en su copia de la guía

for page in "$GUIDE"/pages/*/*.trama; do
    salida=$("$ctl" "$page" --check 2>&1)
    echo "$salida" | grep -q "Valid document" || mal "${page#"$GUIDE"/}: $salida"
done

TMP=$(mktemp -d "${TMPDIR:-/tmp}/kintsugi-guide.XXXXXX")
trap 'rm -rf "$TMP"' EXIT INT TERM

# Un libro y un apartado por línea ("0 3 language/control"), y los errores del índice.
python3 - "$GUIDE" "$TMP/pages.txt" <<'PY' || fallos=$((fallos + 1))
import json, os, sys
guide, out = sys.argv[1], sys.argv[2]
index = json.load(open(os.path.join(guide, "sections.json")))
ok = True
with open(out, "w") as f:
    for b, book in enumerate(index["books"]):
        folder = os.path.join(guide, "pages", book["id"])
        listed = [s["file"] for s in book["sections"]]
        files = sorted(n[:-6] for n in os.listdir(folder) if n.endswith(".trama") and not n.startswith("."))
        groups = {g["id"] for g in book["groups"]}
        for name in sorted(set(files) - set(listed)):
            print("  MAL  pages/%s/%s.trama no está en sections.json" % (book["id"], name)); ok = False
        for name in sorted(set(listed) - set(files)):
            print("  MAL  sections.json nombra %s/%s, que no existe" % (book["id"], name)); ok = False
        if len(listed) != len(set(listed)):
            print("  MAL  sections.json repite un apartado en %s" % book["id"]); ok = False
        for i, s in enumerate(book["sections"]):
            if s["group"] not in groups:
                print("  MAL  %s/%s: el grupo %s no existe" % (book["id"], s["file"], s["group"])); ok = False
            f.write("%d %d %s/%s\n" % (b, i, book["id"], s["file"]))
sys.exit(0 if ok else 1)
PY

# parte K: las líneas K, K + JOBS... de la entrada.
parte() { awk -v k="$1" -v n="$JOBS" 'NR % n == k'; }

# Cada página abierta en la guía, sin el tema del usuario.
abrir_paginas() {   # parte K, en la carpeta W; sale con sus fallos
W=$TMP/w$1; fallos=0
mkdir -p "$W"
parte "$1" < "$TMP/pages.txt" > "$W/pages.txt"
while read -r _ _ nombre; do
    # TRAMA_THREADS=0: con los hilos de dibujo de ThorVG, TSan marca una carrera
    # dentro de ThorVG (SwRenderer::target / SwShapeTask::run) en la página
    # trama/media; es de Trama/ThorVG, no de la guía (pendiente aparte).
    (cd "$W" && XDG_CONFIG_HOME="$W" XDG_CACHE_HOME="$W" SDL_VIDEODRIVER=dummy TRAMA_FRAMES=4 TRAMA_THREADS=0 \
        "$ctl" "$GUIDE/main.pz" -- "$nombre" > "$W/out.txt" 2>&1)
    r=$?
    if [ $r -ne 0 ] || [ -s "$W/out.txt" ]; then
        mal "la guía en $nombre (salida $r): $(cat "$W/out.txt")"
    fi
done < "$W/pages.txt"
touch "$W/pages.fin"
return $fallos
}
# Cada ejemplo de script con ventana (script-X) se ejecuta sin errores (unos
# fotogramas con una ventana falsa): son los que la guía abre con Open window.
# Los de código (code-X con su output-X): lo que imprimen es lo de la página.
mkdir -p "$TMP/scripts" "$TMP/codes"
python3 - "$GUIDE" "$TMP/scripts" "$TMP/codes" <<'PY'
import glob, html, os, re, sys
guide, out, codes = sys.argv[1:4]
for page in sorted(glob.glob(os.path.join(guide, "pages", "*", "*.trama"))):
    source = open(page).read()
    book = os.path.basename(os.path.dirname(page))
    for m in re.finditer(r'<text id="script-([^"]+)"[^>]*>(.*?)</text>', source, re.S):
        name = "%s-%s-%s.pz" % (book, os.path.basename(page)[:-6], m.group(1))
        open(os.path.join(out, name), "w").write(html.unescape(m.group(2)))
    texts = {m.group(1): html.unescape(m.group(2)) for m in re.finditer(r'<text id="((?:code|output)-[^"]+)"[^>]*>(.*?)</text>', source, re.S)}
    for name in texts:
        if name.startswith("code-") and "output-" + name[5:] in texts:
            path = os.path.join(codes, "%s-%s-%s" % (book, os.path.basename(page)[:-6], name[5:]))
            open(path + ".pz", "w").write(texts[name])
            open(path + ".txt", "w").write(texts["output-" + name[5:]].strip() + "\n")
PY
ejecutar_scripts() {
W=$TMP/w$1; fallos=0
cp -R "$TMP/scripts" "$W/scripts"
ls "$W"/scripts/*.pz 2>/dev/null | parte "$1" > "$W/scripts.txt"
while read -r script; do
    (cd "$W/scripts" && XDG_CONFIG_HOME="$W" SDL_VIDEODRIVER=dummy TRAMA_FRAMES=3 TRAMA_THREADS=0 \
        "$ctl" "$script" > "$W/out.txt" 2>&1)
    r=$?
    if [ $r -ne 0 ] || grep -q "❌" "$W/out.txt"; then
        mal "ejemplo ${script##*/} (salida $r): $(head -5 "$W/out.txt")"
    fi
done < "$W/scripts.txt"
touch "$W/scripts.fin"
return $fallos
}

# Sin \r (console.progress), espacios al final de las líneas ni líneas vacías al principio y al final.
trimmed() { python3 -c 'import sys; print("\n".join(l.rstrip() for l in sys.stdin.read().replace("\r", "").split("\n")).strip("\n"))'; }
ejecutar_codigo() {
W=$TMP/w$1; fallos=0
ls "$TMP"/codes/*.pz 2>/dev/null | parte "$1" > "$W/codes.txt"
while read -r code; do
    # En su carpeta: algunos escriben archivos.
    mkdir -p "$W/code"; cp "$code" "$W/code/example.pz"
    (cd "$W/code" && XDG_CONFIG_HOME="$W" SDL_VIDEODRIVER=dummy NO_COLOR=1 timeout 60 "$ctl" example.pz 2>&1 < /dev/null |
        sed 's/\x1b\[[0-9;]*m//g' | trimmed > "$W/out.txt")
    trimmed < "${code%.pz}.txt" > "$W/expected.txt"
    if ! cmp -s "$W/out.txt" "$W/expected.txt"; then
        mal "la salida de ${code##*/}:"; diff "$W/expected.txt" "$W/out.txt" | head -12
    fi
done < "$W/codes.txt"
touch "$W/codes.fin"
return $fallos
}

k=0
while [ $k -lt $JOBS ]; do
    { abrir_paginas $k; a=$?; ejecutar_scripts $k; b=$?; ejecutar_codigo $k; echo $((a + b + $?)) > "$TMP/fallos$k"; } > "$TMP/salida$k" 2>&1 &
    k=$((k + 1))
done
wait
k=0
while [ $k -lt $JOBS ]; do
    cat "$TMP/salida$k"
    if [ -f "$TMP/w$k/pages.fin" ] && [ -f "$TMP/w$k/scripts.fin" ] && [ -f "$TMP/w$k/codes.fin" ]; then
        fallos=$((fallos + $(cat "$TMP/fallos$k")))
    else
        mal "la parte $k no terminó"
    fi
    k=$((k + 1))
done

[ $fallos -eq 0 ] && echo "La guía está bien." || exit 1
