# Chatarra espacial

## De qué va

Un juego 2D de exploración y extracción. Pilotamos una pequeña sonda por restos de naves, recogemos chatarra valiosa y decidimos cuándo regresar. Cuanto más nos adentramos o más tardamos, mayor es el riesgo de perder lo que llevamos.

El gancho está en un bucle corto y repetible: salir, explorar, recoger, arriesgar un poco más o extraer, y usar lo recuperado para mejorar la siguiente partida.

## Objetivo

Crear un prototipo pequeño pero adictivo que tenga una partida completa, decisiones de riesgo y recompensa y una progresión persistente entre partidas.

## Qué queremos aprender

- Organizar escenas, nodos y recursos de un juego 2D.
- Implementar movimiento, colisiones, cámara, entradas y una interfaz de juego.
- Diseñar un bucle jugable con objetivos claros y sesiones cortas.
- Crear amenazas sencillas y comunicar peligro mediante señales visuales y sonoras.
- Gestionar recursos, mejoras, dificultad y guardado local.
- Ajustar controles y ritmo a partir de jugar y observar qué resulta repetitivo.

## Concepto que probaremos

Cada expedición tiene un límite de tiempo y una nave con capacidad limitada. Las piezas comunes dan poco valor; las raras tientan a continuar. El jugador puede activar la extracción en puntos concretos o regresar a la base. Si se queda sin tiempo o la sonda es destruida, pierde parte o todo el botín no asegurado. En la base transforma lo recuperado en mejoras útiles.

## Cómo la desarrollaríamos

1. **Prototipo de movimiento.** Una sala, una sonda controlable, cámara y obstáculos.
2. **Primer bucle.** Añadir chatarra recogible, capacidad de carga, temporizador y extracción.
3. **Tensión y riesgo.** Incluir dos peligros con comportamientos distintos y señales claras para anticiparlos.
4. **Progresión.** Añadir recursos persistentes y unas pocas mejoras que cambien la siguiente expedición.
5. **Pulido del juego.** Ajustar duración, controles, sonidos, efectos y dificultad; probar varias partidas seguidas.
6. **Cierre.** Guardar progreso local y explicar el diseño del bucle y los cambios realizados tras jugar.

## Alcance inicial

- Una zona compacta y partidas de pocos minutos.
- Una salida/extractor, tres tipos de objetos recogibles y dos tipos de peligro.
- Una nave jugable y tres o cuatro mejoras.
- Pantalla de resultados, base entre partidas y guardado local.

## Tecnología candidata

Godot 4 y GDScript para mantener el foco en el diseño y los sistemas 2D. Se podría valorar otro motor si al comenzar hay un objetivo concreto de aprendizaje multiplataforma.

## Terminado cuando

Se puede iniciar una expedición, recoger recursos, decidir cuándo extraer, comprar una mejora y comenzar otra partida con el progreso guardado. El bucle invita a repetir por una decisión o mejora concreta, no solo porque la partida no tenga final.

## Fuera del primer prototipo

Multijugador, generación procedural compleja, narrativa extensa y publicación en tiendas. Primero queremos comprobar que el bucle de juego funciona.

## Prototipo local

El proyecto ya incluye un primer ciclo jugable: controlar la sonda, recoger tres tipos de chatarra, volver a una baliza de extracción antes de que se agote el tiempo, asegurar créditos, comprar mejoras en la base y salir de nuevo. Las minas y un dron perseguidor ponen en riesgo el casco y el botín no asegurado; el radar avisa antes de que aparezca el dron. La recogida, los impactos, la alarma y la extracción tienen señales visuales y sonoras. El progreso se guarda localmente.

### Ejecutar

Abre `project.godot` con Godot 4.3 o posterior y ejecuta la escena principal.

### Controles

- **WASD o flechas:** mover la sonda.
- **E:** extraer cuando estés junto a una de las balizas luminosas.
- **Esc:** pausar o reanudar la expedición.
- **Enter:** iniciar una expedición desde la base o volver a la base desde resultados.
- **1 / 2 / 3 en la base:** comprar capacidad, motor o batería.
- **Mando:** stick izquierdo para moverte; A para iniciar, extraer o confirmar; Start para pausar; X/Y/B para comprar mejoras en la base.

La chatarra se recoge al pasar cerca. Extraer convierte todo el botín de la expedición en créditos; perder el casco o el tiempo hace que se pierda el botín que aún llevabas. Los créditos y mejoras quedan en `user://chatarra_save.json`.

Durante la expedición, la línea bajo el título indica la dirección y distancia aproximada a la baliza más cercana; al llegar, recuerda que **E** asegura el botín.

La rareza del botín depende de la distancia a las balizas: las zonas profundas ofrecen más piezas raras y valiosas, pero exigen más tiempo lejos de una extracción segura y acercan a la sonda a las minas y al dron.

El siguiente ajuste de diseño debería centrarse en jugar varias expediciones seguidas y equilibrar la duración, la capacidad, el valor de cada pieza y la presión de los peligros.
