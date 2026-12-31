# Iconos de Sakura

## Origen

La fiesta de la flor: lo que se lleva y lo que se ve bajo un cerezo. Se pintaron primero seis figuras junto a la flor, la rama y la corteza, en los dos temas, y de ahí salieron las reglas. Se contrastaron con fotos de *Prunus × yedoensis*: pétalo más ancho por encima de la mitad, muesca corta, centro rojo y estambres con su puntita. Están en `apps/bloodmarq/familia_sakura.blood` (`icono` e `icono_mas`).

## Reglas

- Lienzo de 24 por 24, `y` hacia abajo; zona viva de 1,6 a 22,4. De frente, salvo `Cubo` y `Capas`.
- **Cuatro materias.** Rama (`T`, `E`, `B`, `V`), el trazo: gorda donde nace, 0,92, y fina donde acaba, 0,62; paredes, 0,74. Pétalo (`P`, `F`, `M`, `N`): lo que está vivo o dice algo. Papel (`C`): lo que envuelve o se escribe. Oro (`D`): el estambre, uno o dos puntos por figura y nada más.
- **El pétalo lleva siempre su muesca**, 0,14 de su largo, y 0,17 por debajo de 28 puntos. Hondo en la base, claro en la punta. Ancho, de 0,2 a 0,45 de su largo. Es lo que dice de qué familia es.
- La flor son cinco, separados cerca del centro. Desde 6 puntos de radio lleva cinco puntos de oro; menor, solo el del medio. Sobre lo rosa va clara (`E5`); sobre papel, honda (`FO`).
- Las esquinas de los marcos son de 1,6 a 2: son cajas de madera, no pastillas.
- Lo que se monta encima abre un hueco: 0,85 por debajo de 28 puntos y 0,6 por encima.
- Lo que se llena, se llena de pétalos caídos (`N`): se amontonan, no hacen una línea.
- La punta de una flecha son dos pétalos (`A`).
- De día, el papel lleva el canto dibujado (`canto`): blanco sobre blanco no se vería.
- Con el puntero encima cada figura hace su gesto. Al saludar, se mece colgada de arriba, como un farol.
- Sobre una placa se aclara de noche y se oscurece de día. Lo que lleva mucho sin abrirse se tuesta (`radio`).
- Lo que late usa `late(t, n)`: `n` vueltas enteras en 1024 s.

## Ideas propias

| Figura | Qué es |
|---|---|
| `Biblioteca` | Tres poemas de papel colgados de una rama, como en la fiesta |
| `Bandeja` | El cuenco del sake, y el pétalo que cae en él |
| `Favorito` | La flor: su contorno, y llena, abierta |
| `PorLeer` | Un libro abierto del que brota un capullo |
| `Papelera` | El cesto de barrer el parque, con pétalos dentro; la tapa cede |
| `Coleccion` | Un hatillo de tela con su nudo |
| `Agente` | La máscara del zorro que guarda el santuario |
| `Memoria` | Un amuleto de tela con su cordón |
| `Ajustes` | Un blasón de ocho pétalos que engrana |
| `X` | La barra ancha, de papel; la fina, una rama con su capullo |
| `Mundo` | Un globo, y un pétalo que le da la vuelta |
| `Senal` | La flor se deshoja según se lee: los pétalos que quedan son lo que falta |
| `Aviso` | La campanilla de viento, con su tira de papel |
| `Etiqueta` | Un papel de deseos con su cordel |
| `Orden` | Tres varas con su capullo, de más a menos |
| `Dinero` | Una moneda antigua, con el agujero cuadrado |
| `Tarta` | El dulce de tres bolas |
| `Montana` | La de los grabados, con su nieve |
| `Persona`, `Camiseta`, `Peon` | Quimono con flor en el pelo, quimono con su faja y muñeca de madera |

## Decisiones

- `Favorito`, `Ajustes`, `Flor` y `Senal` son flores y no se confunden: cinco pétalos sola; ocho con un aro hueco; con su rama y una hoja; con el corazón gordo, que es donde cae el icono del sitio.
- No se usa la rosa ni la hoja verde: son de Pétalos. La única hoja, la de `Hoja`, es cobriza, como nace la del cerezo.
- `Idioma` lleva un trazo de pincel que se entiende en todas partes; es la única figura con algo escrito.
- El verde sale una vez, en `Tarta`: el dulce es así.

## Vecinos

Una figura nueva se compara con `Biblioteca`, `Coleccion` y `Agente`, a 16 y a 18 puntos, con Retina y sin ella, en los dos temas.
