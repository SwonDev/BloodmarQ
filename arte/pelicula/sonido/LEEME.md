# Banda sonora de la película de BloodmarQ

`sonido-es.wav`, `sonido-en.wav` y `sonido-zh.wav`: 39,5 s exactos, 48 kHz, 24 bits, −14 LUFS, −2,0 dBTP. Solo cambia el tecleo inicial (17, 20 y 5 pulsaciones entre 0 y 0,90 s).

La música es promocional y dinámica, nunca tenebrosa: acordes mayores y abiertos, palmas, platillos y un gancho de cinco notas; sin coro ni tubas.

## Rehacerla

- `BS=/ruta/a/bloodsynth ./haz.sh` rueda la partitura y las voces, y mezcla (necesita `uv` y `ffmpeg`). Lo rodado, unos 45 MB, no está en el repositorio.
- Con todo ya rodado, `./haz.sh` a solas vuelve a mezclar.
- Bloodsynth 0.21.0, revisión `dee673e`, compilado con Blood 0.0.23 en la edición Core (sin bancos de grabaciones).
- `partitura.py propia` y `musica.py propia` rehacen la música hecha solo con Bloodsynth, que se probó y se descartó.

## Archivos

| Archivo | Qué hace |
| --- | --- |
| `partitura.py`, `partitura/` | Escribe y rueda la partitura en el formato de Bloodsynth |
| `musica.py`, `musica/musica.flac` | Monta la música por compases y suma las capas |
| `efectos.py`, `marcas-*.json`, `sincronia-*.txt` | Efectos clavados a la imagen y su error medido |
| `mezcla.py`, `comun.py` | Mezcla, hueco para los golpes y master |

## Procedencia y licencia

- **Bloodsynth** (LordEmonad, MIT; `licencias/bloodsynth-MIT.txt`): todo `sonidos/bloodsynth/`, con la hoja JSON de cada voz, y las pistas de percusión, batería, graves, metales, cuerda y motivo.
  Las voces `ref.*` son síntesis a partir de medidas de grabaciones que Earshot declara CC0; los créditos, toma a toma, están en `licencias/Credits.md`.
- **Codex Sound**, de la película anterior: `sonidos/n2.flac` (la base de la música) y los demás FLAC sueltos de `sonidos/`. Son del proyecto BloodmarQ.
- **Propio de esta mezcla**: el subgrave de los golpes y las salas, calculados en `efectos.py` y `comun.py`.
