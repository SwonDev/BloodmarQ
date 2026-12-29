# Lo que viaja dentro

BloodmarQ se publica con licencia Apache 2.0. La app incluye estos programas, con su licencia al lado:

| Programa | Para qué | Licencia |
|---|---|---|
| [pi-blood](https://github.com/arhen/pi-blood) | Mueve al asistente | MIT; dentro lleva QuickJS (MIT) y gramáticas de highlight.js (BSD de 3 cláusulas) |
| [Splash](https://github.com/incoai/splash) | Ejecuta el modelo | Apache 2.0 |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | Ejecuta el modelo en los demás Mac | MIT |

pi-blood se compila de sus fuentes con [un parche mínimo](empaquetado/pi-blood.patch) para la versión de Blood de este proyecto; los demás van sin modificar.
Quien prefiera [omp](https://github.com/can1357/oh-my-pi) (MIT) para mover al asistente lo elige en el menú, y entonces se descarga.

La app lleva además la [lista pública de sufijos](https://publicsuffix.org) de Mozilla, con licencia [MPL 2.0](https://mozilla.org/MPL/2.0/), para saber de quién es cada sitio antes de proponer una contraseña. Va en `pkg/claves/sufijos.blood`, que conserva esa licencia: es la lista sin comentarios y sin las reglas de una sola palabra, hecha con `herramientas/sufijos.py`.

## Lo que se descarga al usar el navegador

No viaja dentro de la app: cada Mac lo trae de su sitio, y solo si hace falta.

- Las listas para parar anuncios, rastreo y avisos de cookies son [EasyList, EasyPrivacy y EasyList Cookie List](https://easylist.to), de sus autores, con licencia [GPL 3 o CC BY-SA 3.0, a elegir](https://easylist.to/pages/licence.html). BloodmarQ las usa con la segunda y las traduce en el propio Mac a las reglas de WebKit; el traductor es suyo.
- La pestaña privada usa [Tor](https://www.torproject.org), del Tor Project (BSD de 3 cláusulas), en la versión y con la suma de `empaquetado/piezas.lock`. Llega con sus licencias en `docs/`. BloodmarQ no tiene relación con el Tor Project ni es Tor Browser.

Está escrita en [Blood](https://github.com/anomalyco/blood) (MIT) y el vídeo está hecho con [bloodshot](https://github.com/anomalyco/bloodshot) (MIT).
La forma de admitir lo que se suelta en la ventana (`pkg/macos/soltar.blood`) parte de la de [Vein](https://github.com/AidenGeunGeun/Vein) (MIT, © 2026 Aiden Kim).
La dirección del navegador, que se coge entera y guarda lo empezado en cada pestaña nueva (`apps/bloodmarq/navegador.blood`), y la búsqueda por palabras sueltas en la lista de pestañas (`apps/bloodmarq/lista_web.blood`) parten de las de [Artery](https://github.com/nyfeblade/Artery) (MIT, © 2026 Luke Horn).
El navegador retiene lo que se teclea pegado a un atajo (`pkg/macos/pestana.blood`) como lo hace [Artery](https://github.com/nyfeblade/Artery) (MIT, © 2026 Luke Horn).
La forma de transcribir con el reconocimiento de voz de macOS (`herramientas/oido`) parte de la de [macml-blood](https://github.com/pottekkat/macml-blood) (MIT, © 2026 Navendu Pottekkat).
Los modelos no vienen dentro: se descargan de Hugging Face, cada uno con su licencia.

La música y los efectos del vídeo se crearon para él.

Los cuatro sonidos de la app, apagados de fábrica, están hechos con earshot a partir de grabaciones de dominio público.
