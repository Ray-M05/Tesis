# Flujo: nuestras soluciones vistas con `Horario`

Resumen de cómo quedaría la unión entre `problemas_de_asignacion` y `Horario`, la tesis de Dayan Cabrera que describe y valida horarios ya hechos. 

## Qué se quiere

**Abrir la solución de cualquier corrida en el libro de Excel, la página web y el texto que produce `Horario`.** En esos artefactos se puede cambiar una decisión, y las marcas de lo que incumple se recalculan solas.

- **Nosotros buscamos la solución, y `Horario` la muestra y la valida.** Es el reparto que su propio corpus ya describe.
- **Sirve para cualquier dominio,** actual o futuro, sin escribir nada para uno en concreto.
- **Se suma al libro que ya tenemos:** `exportar_xlsx.py` sigue dando su libro estático con las filas marcadas. `Horario` añade un segundo libro, vivo, y su propia comprobación de las reglas.

## El diagrama

`★` es lo nuevo; lo demás ya existe.

```
                      ┌─────────────────────────────────────┐
                      │  dominios/<d>/dominio.lisp           │  el problema
                      │  dominios/<d>/situacion.lisp   ★     │  qué tablas se quieren ver (opcional)
                      └──────────────────┬──────────────────┘
                                         │
                ════════ AL GENERAR: una vez por dominio ═════════════════════════════════
                                         │  generar.lisp
                                         ▼
                      ┌─────────────────────────────────────┐
                      │  análisis: el modelo del problema    │
                      └──────────────────┬──────────────────┘
                                         │  emisión
         ┌───────────────────┬───────────┴──────────┬────────────────────────────────┐
         ▼                   ▼                      ▼                                ▼
  python/                matematica/           verbalizador/                  ★ situacion/
  modelo.py              modelo.tex            descripcion.md                   descripcion.lisp
  las estrategias                                                               datos-fijos.lisp
  exportar_xlsx.py                                                              el problema escrito en
  ★ exportar_horario.py                                                         el lenguaje de Horario
         │
                ════════ AL EJECUTAR: una vez por corrida ════════════════════════════════
         │  python <estrategia>.py --semilla N
         ▼
  python/corridas/<corrida>.json                                        la solución
         │
         │  --exportar
         ├────────────────────────────────┐
         ▼                                ▼
  exportar_xlsx.py                  ★ exportar_horario.py
         │                                │  escribe las decisiones de la corrida
         │                                ▼
         │                          ★ Horario, en otro SBCL
         │                                │  lee: descripción + datos fijos + decisiones
         │                                │  evalúa sus marcas y genera
         ▼                                ▼
  exportacion/<corrida>.xlsx        ★ exportacion/horario/<corrida>.xlsx, .html, .txt
  libro estático:                     libro y página vivos:
  Resumen, Horario, Incumplimientos   la solución editable, rejillas, cuentas y resumen
```

## El orden de las cosas

1. **Al generar un dominio** se escribe, junto a `modelo.py`, `modelo.tex` y `descripcion.md`, **la descripción del problema en el lenguaje de `Horario`**, con sus tablas, sus reglas y sus vistas, y **los datos que no cambian entre corridas**. No hace falta ninguna solución.
2. **Al ejecutar una estrategia** no cambia nada: queda el JSON de la corrida.
3. **Al exportar,** además del libro de siempre, la corrida se convierte en **las decisiones** de cada fila. `Horario` recibe la descripción, los datos fijos y esas decisiones, y produce sus tres artefactos.
4. **Al final se comprueba:** el resumen que calcula `Horario` tiene que dar los mismos valores que la corrida, y las filas que marca, las mismas que el libro de `exportar_xlsx.py`.

## Qué recibe `Horario` y de dónde sale

| Recibe | Qué es | Sale de | Cambia con |
|---|---|---|---|
| `descripcion.lisp` | las tablas, las reglas como marcas (dura: problema; blanda: advertencia) y las vistas | el modelo del dominio y, si existe, `situacion.lisp` | el dominio |
| `datos-fijos.lisp` | las filas de cada entidad, y las de la solución sin decisiones | el modelo del dominio | el dominio |
| `decisiones.lisp` | lo que decidió la estrategia en cada fila | el JSON de la corrida | cada corrida |

`Horario` no recibe pesos, ni el valor de las restricciones, ni dónde se incumple: todo eso lo calcula él, a partir de las reglas.

## Cómo funciona

**Dos procesos.** `Horario` corre en un SBCL aparte, que lanza `exportar_horario.py`. Los dos sistemas no caben en una imagen: el paquete `situacion.analisis` de `Horario` tiene el apodo `analisis`, que es el nombre de nuestra capa 2.

**La traducción es genérica.** Sale de lo que el análisis ya sabe de cada restricción: su forma y la familia de su consulta.

| Del modelo | En `Horario` |
|---|---|
| una entidad | una tabla, con sus slots como columnas fijas |
| la combinación | la tabla de la solución: la identidad y sus datos son fijos, y cada decisión es una columna editable |
| una restricción de una fila, o un cruce contra una tabla de datos | una marca sobre la fila |
| un choque por parejas o una relación ordenada | una columna que cuenta con cuántas otras filas se cumple la condición, y una marca si es mayor que 0 |
| una cota | una tabla con una fila por tupla de su `:para`, su cuenta y una marca si sobra o falta |
| un minimax | la cuenta en la tabla de su parámetro, y una marca en el máximo |
| la celda y la clave de un choque | una rejilla por defecto, que enseña el choque en la casilla |
| el valor de cada restricción | el resumen, calculado como `evaluar` |

**Lo propio de cada dominio,** las rejillas que no salen de un choque, las etiquetas y los textos, va en `dominios/<d>/situacion.lisp`: un archivo de anotaciones como `verbalizador.lisp`. El DSL no cambia.

**Lo que el lenguaje de `Horario` no puede expresar** da un error al generar, con el nombre de la restricción.

## Cómo se usaría

```bash
sbcl --script generar.lisp <d> --estrategias goloso --ejecutar --exportar xlsx horario
cd salida/<d>/python && py exportar_horario.py corridas/<corrida>.json
```
