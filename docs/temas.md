# Familias de temas

Un tema es un mundo: colores, materia, iconos, sonidos y palabras. La sangre es la de la casa y vive en `apps/bloodmarq/sangre.blood`. Las demás familias van cada una en su archivo y solo se compila la que se usa.

## Añadir una

1. **`apps/bloodmarq/familia_<clave>.blood`**, con una función que devuelve `Familia`. El ejemplo es `familia_clasica.blood`. Todos los archivos comparten espacio de nombres: tus constantes y funciones acaban en `_<clave>`. Dentro del sombreador no hace falta, cada familia tiene el suyo.
2. **Una línea en el registro**, `Familia.de` (`materia.blood`): `2 => .Some(familia_gentil())`. El número, de 1 a 22, no se cambia ni se reutiliza: de él salen los de sus temas, `100 + 40 × (número − 1) + puesto`, que es lo que se guarda. Por lo mismo, un tema nuevo va siempre al final de los suyos.
3. **`apps/bloodmarq/sonidos/<clave>/`**, con sus sonidos: CAF, AAC, mono, 48 kHz, `<archivo>-<toma>.caf`.
4. **Sus textos** en `herramientas/catalogo.json`: nombre, frase, nombres de los temas y palabras propias.

Nada más hay que tocar: Ajustes, la bienvenida, la paleta de órdenes, el asistente, la miniapp y el empaquetado leen el registro.

## `Familia`

| Campo | Qué es |
|---|---|
| `numero`, `clave` | El del registro, y una palabra en minúsculas de la `a` a la `z` |
| `nombre`, `dice` | Cómo se llama y una frase, en español |
| `cuantos`, `nombre_de`, `tema` | Cuántos temas (40 como mucho) y cada uno por su puesto, desde 0. Los nombres no se repiten entre familias |
| `cara` | El puesto del que se ofrece al estrenar la app |
| `privados` | Los dos puestos de lo privado; el segundo, por si el primero es el que hay puesto |
| `tinta` | El color de subrayar: uno de `TINTAS` |
| `sombreador` | Su texto de Metal |
| `corre` | Si se mueve sola. Con `false` no pinta nada en reposo |
| `cuelga` | Si algo cuelga del borde de arriba |
| `sonido` | `Sonido` → `Ficha_sonido`, o nada si calla. `pie` es dónde golpea dentro del archivo, en milésimas; `ve` se copia de `x.ficha()` |
| `ambiente` | Si lleva ramas en los márgenes y pétalos que caen. Es opcional y, sin él, no cuesta nada: ver «El ambiente» |
| `muelle` | Los muelles de las piezas comunes, a su manera; `como_en_casa` los deja igual |
| `palabra` | Un texto de la casa dicho a su manera; con `sin_palabras` valen los de `NEUTROS` |

## Los colores

`tema` devuelve un `Tema` con `indice: 0`. Los nombres son los de la casa, pero significan esto:

| Color | Para qué |
|---|---|
| `fondo`, `panel`, `elevada` | La ventana, el panel de la lista y lo que se levanta de él |
| `tinta`, `media`, `suave` | Las tres letras |
| `sangre_fina` | El color vivo: acentos, marcas y rayas |
| `sangre` | La placa de lo elegido y de los botones. Encima va `sobre` |
| `honda` | La misma, más intensa. Encima también va `sobre` |
| `brillo` | Luces y bordes |
| `hueso` | Lo que no es materia: el trazo y las paredes de los iconos |
| `acento_texto` | El acento, cuando es una letra |

## El sombreador

Un texto con las diez funciones de `CONTRATO`, documentadas junto a él en `materia.blood`: `icono`, `piel`, `cortina`, `hilo`, `espera`, `arco`, `puente`, `telon`, `vena` y `muestra`. Cada una recibe una `Pieza` y devuelve el color ya multiplicado por su opacidad.

- `z.p` va en puntos desde el centro; `z.p + z.medio`, desde la esquina. `z.t` es el tiempo en segundos y da la vuelta a los 1024: lo periódico tiene que encajar o el salto se nota.
- `z.tinte` trae los colores del tema, en luz lineal, más `claro`, `lustre` (0,12 mate, 1 satinado, 1,75 brillante) y `cual`, el puesto en la familia. A partir de `cuantos`, `cual` es un color de subrayar o de un grupo de pestañas.
- Ya hay `smin`, `smax`, `azar`, `azar2`, `ruido`, `gira`, `circ`, `seg`, `caja`, `arco_de`, `cubre(distancia, aa)` y `encima(a, b)`.
- `piel` lleva letra encima: por dentro no puede brillar más de lo que `sobre` aguanta.
- `telon` tapa la ventana entera con `agita` a 1 y `lleno` a 0. Si no, se ve el cambio.
- `muestra` pinta la tarjeta de Ajustes, 134 × 74, y deja lisa la franja de abajo, donde va el nombre.
- No uses `#define`: en el muestrario conviven todas las familias.
- **La pila de la gráfica.** Lo que se llama aparte se la pide, y se nota: en Sakura, 60 MB más de memoria. Si una función de dibujo se usa en muchos sitios, márcala `static inline __attribute__((always_inline))`, y no pases de mano en mano una estructura grande de colores: ponla en una tabla `constant` y pasa la referencia (`LUCES`).
- El puente recorre todo el borde compartido (`z.canto`, la mitad de lo que mide) y cada vara se parte a su hora: sale de `z.tope`.

**Ranuras.** Hay ocho por ventana: 1 a 4, la sangre; 5 a 7, las familias que se ven o están a punto (una ranura por familia); 8, el muestrario, con las tarjetas de todas, que solo se compila al ir a elegir tema. Al cambiar de familia se compila en otro hilo y el telón no cae hasta que está.

## El ambiente

Lo que vive en los márgenes, `apps/bloodmarq/ambiente.blood`. Solo lo lleva quien pone `ambiente: true` y da una undécima función, `ambiente`; a las demás no se les añade ni un `case` ni un reloj.

- **Seis piezas**, por `z.figura`: la rama de la esquina (`radio`, su tamaño; `extra` a 1, entra por la izquierda; `agita` a 1, con la luna detrás), la enredadera (`lleno`, lo que ha trepado; `radio`, semilla), los pétalos del suelo (`agita`, cuántos), una ráfaga en toda la ventana (`agita`, cuántos; `lleno`, cuál; `extra`, hacia dónde), el que se posa, al final de su caja (`extra`, lo que tarda; `lleno` a 1, se va), y una ramita suelta (`radio`, tamaño). En las que caen, `z.t` son los segundos que llevan.
- **Dónde.** La cornisa, que es `cortina`; el canto de la navegación; la esquina de los vacíos y del lector; bajo las secciones de Ajustes; el final de la ficha y de la charla sin empezar. Siempre detrás de lo que se lee, y nunca donde no cabe: si la ventana se estrecha, se recogen.
- **La luna** solo sale en los vacíos y en la bienvenida: detrás de una lista llena de portadas sería ruido.
- **El reloj se para.** El aire corre mientras cae una ráfaga, mientras alguien usa la app y en las portadas; si no, `Remanso` lo frena y lo duerme, y al volver sigue por donde iba. `z.t` no avanza, así que repintar no mueve nada.
- **Cuándo caen.** `Gustos.petalos`: nunca; a veces, cada dos a seis minutos; a menudo, cada medio a dos. También al guardar, al vaciar la bandeja y al terminar una descarga (`petalos_por`).
- Con «Reducir movimiento», las ramas quietas y ningún pétalo.

`v.paint_rect` solo pinta si va antes que los hijos de su caja: las ramas se piden lo primero.

## Los iconos

Las 144 figuras de `Icono`, del 0 al 143, cada una con su `case`: el número es el de `Icono.numero`. Lienzo de 24 con la zona viva entre 3 y 21. Se leen a 18 puntos. `lleno` dice algo en `Favorito` (2), `Visto` (20), `Muestra` (24), `Subrayado` (35), `Plegado` (36, gira), `Chip` (66) y `Senal` (131, cuánto queda por leer).

```
.tools/blood/bin/blood run bloodmarq.galeria.main -- <tema> <página>
```

Páginas 0, 1 y 2. Clásica empieza en el tema 100.

## Pruebas

`apps/bloodmarq/materia_tests.blood` recorre el registro, así que una familia nueva queda probada al apuntarla: números y nombres, contrastes, las diez funciones y las 144 figuras, que Metal lo compile, que estén los sonidos y que ningún texto hable de sangre. La primera prueba fija los colores y los números de la sangre: no se toca.

## Medir

Ninguna familia gasta más que la sangre. Con una biblioteca de prueba (`BLOODMARQ_DATOS`) y sin guion, a los 25 s de abrir se mira dos veces, con 20 s entre medias, el tiempo del hilo principal: `ps -M -p <proceso>`, segunda línea. El total no sirve: incluye el trabajo de fondo.

| 31-12-2026 | Hilo principal | Memoria |
|---|---|---|
| Sangre, antes de las familias | 7,1 % | 413 MB |
| Sangre | 6,8 % | 424 MB |
| Clásica | 0,7 % | 204 MB |

Con ambiente se mide de otra manera: hay que cerrar la hoja de lo nuevo, que es una portada y corre siempre, y parar las barras de avance, que repintan la ventana entera. Segundo a segundo, sin nadie tocando el Mac:

| 31-12-2026 | Hilo principal | Memoria |
|---|---|---|
| Sangre | 1 a 2 % | 432 MB |
| Sakura, en reposo | 0 % | 216 a 226 MB |
| Sakura, mientras cae una ráfaga | 0 a 2 % | la misma |
| Clásica | 0 % | 225 MB |

Con la hoja de lo nuevo abierta y una barra en marcha, Sakura gasta lo que la sangre: 4,1 % y 435 a 444 MB, frente a 3,9 % y 415.

Con «Reducir movimiento», todo quieto: `z.t` no avanza.
