# Lo que viaja dentro

BloodmarQ se publica con licencia Apache 2.0. La app incluye estos programas, con su licencia al lado:

| Programa | Para qué | Licencia |
|---|---|---|
| [pi-blood](https://github.com/arhen/pi-blood) | Mueve al asistente | MIT; dentro lleva QuickJS (MIT) y gramáticas de highlight.js (BSD de 3 cláusulas) |
| [Splash](https://github.com/incoai/splash) | Ejecuta el modelo | Apache 2.0 |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | Ejecuta el modelo en los demás Mac | MIT |
| [TinyASR](https://github.com/dkaraush/tinyasr) | Entiende la voz | Apache 2.0 |

pi-blood se compila de sus fuentes con [un parche mínimo](empaquetado/pi-blood.patch) para la versión de Blood de este proyecto; TinyASR se compila de las suyas, y los demás van tal como los publican sus autores.
Quien prefiera [omp](https://github.com/can1357/oh-my-pi) (MIT) para mover al asistente lo elige en el menú, y entonces se descarga.

La app lleva además la [lista pública de sufijos](https://publicsuffix.org) de Mozilla, con licencia [MPL 2.0](https://mozilla.org/MPL/2.0/), para saber de quién es cada sitio antes de proponer una contraseña. Va en `pkg/claves/sufijos.blood`, que conserva esa licencia: es la lista sin comentarios y sin las reglas de una sola palabra, hecha con `herramientas/sufijos.py`.

## Lo que se descarga al usar el navegador

No viaja dentro de la app: cada Mac lo trae de su sitio, y solo si hace falta.

- Las listas para parar anuncios, rastreo y avisos de cookies son [EasyList y EasyPrivacy](https://easylist.to), con licencia [GPL 3 o CC BY-SA 3.0, a elegir](https://easylist.to/pages/licence.html), que BloodmarQ usa con la segunda, y [EasyList Cookie List](https://secure.fanboy.co.nz/fanboy-cookiemonster.txt), con licencia [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/); las tres, de The EasyList authors. BloodmarQ las traduce en el propio Mac a las reglas de WebKit; el traductor es suyo.
- Las reglas de YouTube se ponen al día con [quick-fixes.txt de uBlock Origin](https://github.com/uBlockOrigin/uAssets), de sus autores, con licencia [GPL 3](https://github.com/uBlockOrigin/uAssets/blob/master/LICENSE). BloodmarQ no la lleva dentro ni ejecuta nada de ella: cada Mac la trae y lee solo qué valores añadir a la petición de un vídeo y qué nombres quitar de la respuesta. Que la espera la ordena el servidor lo explica [brave-yt-sabr-fix.js](https://github.com/brave/adblock-resources), de Brave (MPL 2.0); el guion de BloodmarQ es propio.
- La pestaña privada usa [Tor](https://www.torproject.org), del Tor Project (BSD de 3 cláusulas), en la versión y con la suma de `empaquetado/piezas.lock`. Llega con sus licencias en `docs/`. BloodmarQ no tiene relación con el Tor Project ni es Tor Browser.

Lo que el asistente recuerda de la persona (`apps/bloodmarq/recuerdos.blood`) sigue el modelo de [Engram](https://github.com/Gentleman-Programming/engram) (MIT, © 2026 Alan Buscaglia): conclusiones cortas con su tipo y su tema, lo nuevo de un tema sustituye a lo viejo y lo deja como historia, lo que se parece se mira por si choca, y cada tipo se repasa a su tiempo. Está escrito de nuevo en Blood y se comprueba con lo que contesta su 3.9.0; el programa no viaja dentro. BloodmarQ no tiene relación con el proyecto Engram.

La familia de temas «Pétalos» es un homenaje a [Gentle Shell](https://github.com/Gentleman-Programming/gentle-shell-gpui) (MIT, © 2026 Gentleman Programming y colaboradores): de allí vienen la rosa, el caballero y la idea de sus escenas de pétalos, aurora, luciérnagas, estanque y farolillos (MIT, © 0toshigami). Está dibujada de nuevo en `apps/bloodmarq/familia_petalos.blood`, sin su código ni sus imágenes. BloodmarQ no tiene relación con el proyecto Gentle Shell.

Está escrita en [Blood](https://github.com/anomalyco/blood) ([MIT](licencias/Blood.txt), © 2026 Anomaly), que trae partes de otros proyectos: sus avisos están en [Blood-terceros](licencias/Blood-terceros.md) y la licencia de los datos de Unicode, en [Unicode](licencias/Unicode.txt); y su película se hace con [bloodshot](https://github.com/anomalyco/bloodshot) (MIT) y suena con [Bloodsynth](https://github.com/LordEmonad/bloodsynth) (MIT, © 2026 The Emonad Foundation).
La forma de admitir lo que se suelta en la ventana (`pkg/macos/soltar.blood`) parte de la de [Vein](https://github.com/AidenGeunGeun/Vein) ([MIT](licencias/Vein.txt), © 2026 Aiden Kim).
La dirección del navegador, que se coge entera y guarda lo empezado en cada pestaña nueva; la lista de pestañas, que se busca por palabras, por lo que dicen las páginas y en la que se marcan varias; las sesiones con nombre; los atajos de buscador, y mirar el formulario antes de dormir una página parten de [Artery](https://github.com/nyfeblade/Artery) ([MIT](licencias/Artery.txt), © 2026 Luke Horn).

Los PDF los dibuja y los lee [Sanguina](https://github.com/rafadc/sanguina) ([MIT](licencias/Sanguina.txt), © 2026 Rafa de Castro), con los cambios de [Hyssop](https://github.com/nathanhoulamy/hyssop) ([MIT](licencias/Hyssop.txt), © 2026 The Hyssop contributors) y unos pocos nuestros; está en `pkg/sanguina`, y su README dice qué hay de cada uno. Dentro van letras de PDFium (BSD de 3 cláusulas, © 2014 The PDFium Authors), la lista de glifos y las tablas de caracteres asiáticos de Adobe (BSD de 3 cláusulas) y el diccionario de Brotli (MIT): sus avisos acompañan a la licencia de Sanguina. De Hyssop son también las cuentas con que una hoja cambia de colores por la noche (`apps/bloodmarq-pdf/colores.blood`) y, rehechas, las ideas de leer cada PDF en un programa encerrado y de cómo se pasa de letras a renglones (`pkg/pliego`). BloodmarQ no tiene relación con ninguno de los dos.
Que la barra, el candado y lo que habla de «esta página» salgan del documento que ha llegado, y no del que se ha pedido (`pkg/macos/web.blood`), y qué enlaces de otras apps se admiten y cómo esperan su turno (`pkg/macos/de_fuera.blood`), parten también de Artery: `native/page_identity.blood`, `native/live_document.blood` y `native/system_sessions.blood`.
Lo que la app entiende de YouTube (`pkg/youtube`) parte de [BloodyTube](https://github.com/harshabuddala/bloodytube) ([MIT](licencias/BloodyTube.txt), © 2026 harshabuddala) y de [Bloodym](https://github.com/gusquadri/bloodym), de donde viene el suyo ([MIT](licencias/BloodyTube.txt), © 2026 Gustavo Quadri): cómo presentarse sin cuenta, buscar un dato a cualquier hondura y sacar los capítulos de una descripción. El vídeo lo reproduce macOS; de los descodificadores y el motor de sonido de esos proyectos no viaja nada. BloodmarQ no tiene relación con ellos, ni con YouTube ni con Google.
El navegador retiene lo que se teclea pegado a un atajo (`pkg/macos/pestana.blood`) como lo hace [Artery](https://github.com/nyfeblade/Artery) ([MIT](licencias/Artery.txt), © 2026 Luke Horn).
El texto entero de cada una de esas licencias está en `licencias/` y viaja dentro de la app.
Los modelos no vienen dentro: se descargan de Hugging Face, cada uno con su licencia, cuando hacen falta. Estos son:

| Modelo | De dónde se trae | Parte de | Licencia |
|---|---|---|---|
| Qwen4 35B A3B | [Abiray](https://huggingface.co/Abiray/Qwen4-35B-A3B-GSQ-RCO-Uncensored-abliterated-GGUF) y [AtomicChat](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-Uncensored-GSQ-RCO-GGUF) | [Qwen](https://huggingface.co/Qwen/Qwen4-35B-A3B) e [ISTA DASLab](https://huggingface.co/ISTA-DASLab/Qwen4-35B-A3B-GSQ-RCO-GGUF) | Apache 2.0 |
| Muse Glimmer 1.5 30B | [AtomicChat](https://huggingface.co/AtomicChat/Muse-Glimmer-1.5-30B-Uncensored-GGUF) | [Muse Glimmer](https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B) | Apache 2.0 |
| Qwen3.5 9B | [HauhauCS](https://huggingface.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive) | [Qwen](https://huggingface.co/Qwen/Qwen3.5-9B) | Apache 2.0 |
| Qwen3.5 4B | [mradermacher](https://huggingface.co/mradermacher/Huihui-Qwen3.5-4B-abliterated-GGUF) | [Qwen](https://huggingface.co/Qwen/Qwen3.5-4B), por [huihui-ai](https://huggingface.co/huihui-ai/Huihui-Qwen3.5-4B-abliterated) | Apache 2.0 |
| EmbeddingGemma 2 | [ggml-org](https://huggingface.co/ggml-org/embeddinggemma-2-GGUF) | [Google](https://huggingface.co/google/embeddinggemma-2) | Apache 2.0 |
| Los de la voz | [TinyASR](https://huggingface.co/TelegramMessenger/TinyASR) | Incluyen el detector de voz [Silero VAD](https://github.com/snakers4/silero-vad) ([MIT](licencias/Silero.txt), © 2020 Silero Team) | Apache 2.0 |

Las portadas, los iconos y los nombres de otros proyectos que se ven en las capturas del README son de sus autores. Salen porque la app enseña lo que se guarda en ella; BloodmarQ no tiene relación con ellos.

La familia de temas «Undaload» lleva los colores y rehace el agua de puntos de [Undaload](https://github.com/SwonDev/Undaload) ([MIT](licencias/Undaload.txt), © 2026 SwonDev), del mismo autor que esta app. Sus sonidos (`apps/bloodmarq/sonidos/undaload`) se hicieron para ella y no llevan grabaciones de terceros.

La música y los efectos del vídeo se crearon para él.

Los sonidos de la app (`apps/bloodmarq/sonidos`) se crearon para ella y después se recortaron, se filtraron y se igualaron de volumen. Los que cuentan varias cosas seguidas, como la rotura de las hebras o el vaso que se llena, están montados con varias de esas tomas. No llevan grabaciones ni bibliotecas de terceros.
