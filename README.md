# KintsugiGuide

![KintsugiGuide](docs/preview.png)

La guía de Kintsugi y Trama en una ventana: los ejemplos se cambian y se
ejecutan en la misma página. Escrita en Kintsugi. Cómo instalarlo todo: el README de
[Kintsugi](https://github.com/joselmy-diaz/Kintsugi#instalar).

```sh
kintsugictl main.pz               # hace falta Trama
kintsugictl main.pz -- neural     # abre en un apartado (o trama/colors)
kintsugictl run 'kintsugi-guide#/trama/colors'   # la instalada, en un apartado: para dar un enlace
kintsugictl install main.pz       # en el menú de aplicaciones, como kintsugi-guide
```

En un navegador (los ejemplos se ejecutan en este equipo, así que pide permiso):

```sh
kintsugictl module allow library.pz
kintsugictl server main.pz --computer --open
```

La instalada detecta los cambios de esta carpeta: al abrirla se reinstala sola
(`!# dev` en `project.pz`).

| Ruta | Qué hay |
|---|---|
| `pages/language/`, `pages/trama/` | Los dos libros: un documento `.trama` por apartado |
| `sections.json` | Los apartados de cada libro, en orden y por grupos |
| `src/books.pz` | Qué está abierto, el buscador y lo que se recuerda |
| `src/examples.pz` | Leer, editar y ejecutar los ejemplos |
| `library.pz` | Lo que hace en el equipo: leer las páginas, ejecutar los ejemplos y recordar dónde ibas. En un navegador es un módulo |
| `components/` | Lo que se ve: `shell.pz` (barras y página) y `examples.pz` |
| `components/pieces.pz` | Las piezas que se repiten: pestañas, botones, etiquetas |

- **Un apartado nuevo:** su `.trama` en `pages/LIBRO/` y su línea en `sections.json`.
- **Sus ejemplos:** `<text id="code-X">` con `<text id="output-X">` (lo que imprime), con
  `preview-X` (marcado de Trama) o `<text id="script-X">` (con ventana; `result-X` es su dibujo).
- Lo que escribe: `~/.config/kintsugi-guide/state.json` (la última página) y
  `~/.cache/kintsugi-guide/` (vistas previas y capturas). Nunca su propia carpeta.
- **Pruebas:** `tests/pages.sh` abre cada página, ejecuta todos los ejemplos y compara su salida
  con la de la página; `tests/ui.sh` usa la ventana con ratón y teclado grabados. Las dos aceptan
  la ruta de otro `kintsugictl`. En Trama son las pruebas `TramaGuide_pages` y `TramaGuide_ui`.
- Hace falta un `kintsugictl` con las bibliotecas `neural` y `karakuri` para sus ejemplos.

## Licencia

Gratis para uso personal, estudio y organizaciones sin ánimo de lucro ([PolyForm Noncommercial 1.0.0](LICENSE)). Una
empresa, o cualquier uso comercial, necesita una [licencia de pago](COMMERCIAL-LICENSE.md).
