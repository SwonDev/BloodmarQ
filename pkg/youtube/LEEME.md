# Lo que depende de cómo es YouTube

Todo lo que se rompe cuando YouTube cambia está en esta carpeta. No sale a la red ni guarda nada: dice qué preguntar y entiende lo que contestan.

| Si falla… | Mira | Qué suele haber cambiado |
|---|---|---|
| Ver un vídeo | `pedir.blood`, `pide_ver` · `video.blood`, `leer_emision` | La versión con que se presenta la app, o que esa forma de presentarse ya no reciba `hlsManifestUrl` |
| Traer una lista | `lista.blood`, `fila_nueva` y `recorrer` | El nombre de la fila (`lockupViewModel`) o el de la continuación |
| Canal, duración, fecha | `video.blood`, `leer_ficha` | `videoDetails` o `playerMicroformatRenderer` |
| Capítulos | `video.blood`, `leer_capitulos` | `macroMarkersListRenderer` |
| Lo que se dice | `video.blood`, `leer_pistas` y `leer_frases` | `captionTracks`, o que la dirección de los subtítulos venga vacía |

## Saber qué se ha roto

Con la app compilada, desde una conexión de casa:

```sh
BloodmarQ youtube https://www.youtube.com/watch?v=aircAruvnKk
BloodmarQ youtube "https://www.youtube.com/playlist?list=PLZHQObOWTQDNU6R1_67000Dx_ZCJB-3pi"
```

Pregunta cada cosa por separado y dice cuál va y cuál no. Acaba con 0 si va todo. No abre la biblioteca ni deja nada apuntado.

Si dice que YouTube pide comprobar que eres una persona o que no deja preguntar más, no se ha roto nada: se ha preguntado demasiado desde esa conexión. Espera una hora.

## Arreglarlo

1. Mira qué contesta ahora: la petición está en `pedir.blood`, y se repite igual con `curl`.
2. Recorta la respuesta, **quita de ella tu dirección IP** y cambia con ella la muestra de `muestras/`.
3. Arregla el lector hasta que `blood test youtube` vuelva a pasar.

Si lo que falla es ver, prueba antes otras formas de presentarse: la que sirve es la que contesta con `streamingData.hlsManifestUrl`. Mientras no haya ninguna, la app abre la página normal: nadie se queda sin ver su vídeo.

Las reglas de la página web van aparte y se ponen al día solas: `apps/bloodmarq/youtube.blood`.
