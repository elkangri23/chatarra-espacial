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

El proyecto ya incluye un primer ciclo jugable: controlar la sonda, recoger tres tipos de chatarra, volver a una baliza de extracción antes de que se agote el tiempo, asegurar créditos, comprar mejoras en la base y salir de nuevo. Las minas y un dron perseguidor ponen en riesgo el casco y el botín no asegurado; el radar avisa antes de que aparezca el dron. La recogida, los impactos, la alarma y la extracción tienen señales visuales y sonoras; los impactos sacuden brevemente la cámara y muestran la dirección del peligro. Chatarra, minas, dron, balizas, campo de botín y campo de peligros tienen escenas independientes. El campo de botín gestiona las apariciones y la rareza según la distancia de extracción, mientras cada pieza define su valor y espacio de bodega; las minas cambian de posición entre expediciones y dejan un margen alrededor de las balizas. El progreso se guarda localmente.

### Ejecutar

Abre `project.godot` con Godot 4.3 o posterior y ejecuta la escena principal.

### Controles

- **WASD o flechas:** mover la sonda.
- **E:** extraer cuando estés junto a una de las balizas luminosas.
- **Espacio:** impulso de evasión; se recarga en unos segundos y vuelve a estar listo al comenzar cada expedición.
- **Esc:** pausar o reanudar la expedición; también se pausa al cambiar a otra ventana. El mundo, las animaciones y el audio se congelan mientras la partida está en pausa.
- **Enter:** iniciar una expedición desde la base o volver a la base desde resultados.
- **1 / 2 / 3 / 4 en la base:** comprar capacidad, motor, batería o blindaje; la consola muestra el nivel y el precio de cada mejora.
- **Mando:** stick izquierdo para moverte; A para iniciar, extraer o confirmar; RB/R1 para impulso; Start para pausar; X/Y/B/LB para comprar mejoras en la base.

Las asignaciones de teclado y mando se agrupan en [game_input_bindings.gd](scripts/game_input_bindings.gd), para que ambos métodos compartan las mismas acciones de juego sin mezclar el mapeo con la lógica de expedición.

La chatarra se recoge al pasar cerca. Cada pieza y cada mina son escenas independientes con sus propias áreas y señales; la chatarra se distingue por silueta: círculo para turquesa, rombo para ámbar y triángulo para coral. Cada salida ofrece un contrato aleatorio de recogida, valor de carga o extracción sin daños; completarlo añade créditos al botín asegurado. Extraer convierte todo el botín de la expedición en créditos; perder el casco o el tiempo hace que se pierda el botín que aún llevabas. La pantalla de resultados desglosa las piezas recogidas, el progreso del contrato, el casco, la duración y el tiempo restante, y señala el puesto si la extracción entra entre los tres mejores botines. En la base se pueden mejorar la bodega, el motor, la batería y el blindaje. El saldo, las mejoras, las estadísticas y los tres mejores botines quedan guardados en `user://chatarra_save.json`; la base muestra esa clasificación entre partidas.

Durante la expedición, la línea bajo el título indica en ocho direcciones la orientación y distancia aproximada a la baliza más cercana; al llegar, recuerda que **E** asegura el botín.

La rareza del botín depende de la distancia a las balizas: las zonas profundas ofrecen más piezas raras y valiosas, pero exigen más tiempo lejos de una extracción segura y acercan a la sonda a las minas y al dron. El HUD avisa con dirección y distancia cuando una mina se acerca. Los últimos 20 segundos tienen un aviso visual y sonoro. El dron entra desde el borde más alejado de la sonda y alterna entre fijar su posición actual y anticipar su trayectoria; el HUD nombra el ataque y el marcador señala el punto previsto durante la carga.

El siguiente ajuste de diseño debería centrarse en jugar varias expediciones seguidas y equilibrar la duración, la capacidad, el valor de cada pieza y la presión de los peligros.
