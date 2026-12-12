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
- Dos balizas de extracción, tres tipos de chatarra, kits de reparación y dos tipos de peligro.
- Una nave jugable y tres o cuatro mejoras.
- Pantalla de resultados, base entre partidas y guardado local.

## Tecnología candidata

Godot 4 y GDScript para mantener el foco en el diseño y los sistemas 2D. Se podría valorar otro motor si al comenzar hay un objetivo concreto de aprendizaje multiplataforma.

## Resolución

La zona de juego se diseña a 1280 × 720. En modo ventana, el tamaño mínimo es 1024 × 576 para mantener legible el HUD. Si la ventana cambia de proporción, se conserva la relación 16:9 y se añaden bandas laterales o arriba y abajo para evitar deformar el campo y el HUD.

## Terminado cuando

Se puede iniciar una expedición, recoger recursos, decidir cuándo extraer, comprar una mejora y comenzar otra partida con el progreso guardado. El bucle invita a repetir por una decisión o mejora concreta, no solo porque la partida no tenga final.

## Fuera del primer prototipo

Multijugador, generación procedural compleja, narrativa extensa y publicación en tiendas. Primero queremos comprobar que el bucle de juego funciona.

## Prototipo local

El proyecto ya incluye un primer ciclo jugable: controlar la sonda, recoger tres tipos de chatarra, hallar kits de reparación, volver a una baliza de extracción antes de que se agote el tiempo, asegurar créditos, comprar mejoras en la base y salir de nuevo. Cada kit restaura un punto de casco, no ocupa bodega y solo se puede recoger cuando la sonda está dañada. Las minas y un dron perseguidor ponen en riesgo el casco y el botín no asegurado; el radar avisa antes de que aparezca el dron. La recogida, los impactos, la alarma y la extracción tienen señales visuales y sonoras; los impactos sacuden brevemente la cámara y muestran la dirección del peligro. Chatarra, minas, dron, balizas, campo de botín y campo de peligros tienen escenas independientes. El campo de botín gestiona las apariciones y la rareza según la distancia de extracción, y evita colocar piezas junto a minas siempre que haya posiciones despejadas; cada pieza define su valor y espacio de bodega. Las minas cambian de posición entre expediciones, conservan separación entre ellas y dejan un margen alrededor de las balizas. Si escasean las posiciones con separación ideal, el generador elige las más despejadas disponibles. Las estrellas del campo parpadean suavemente y se congelan al pausar. El progreso se guarda localmente; si el archivo principal falla, el juego intenta restaurar una copia válida y avisa cuando lo consigue.

### Ejecutar

Abre `project.godot` con Godot 4.3 o posterior y ejecuta la escena principal.

### Controles

- **WASD o flechas:** mover la sonda.
- **E:** asegurar la carga cuando estés junto a una de las balizas luminosas; un anillo tenue marca el alcance y se refuerza al entrar. La sonda no puede extraer con la bodega vacía.
- **Espacio:** impulso de evasión; durante 0,28 segundos evita el daño de minas y dron. Si no marcas una dirección, avanza hacia donde mira la sonda. Se recarga en unos segundos y vuelve a estar listo al comenzar cada expedición; el resplandor del motor se intensifica en ámbar mientras recarga y pasa a turquesa al completarse, o a amarillo durante el impulso. Cuando está listo, permanece tenue incluso en reposo. Un tono breve avisa cuando termina la recarga y puede sustituir un sonido rutinario; las señales de contrato y peligro tienen prioridad.
- **Kits de reparación:** aparecen ocasionalmente en el campo y son más probables en zonas profundas; su «+» verde y destello orbital los distinguen; si el casco está dañado, el kit más cercano se resalta con un anillo verde. Restauran un punto de casco y se conservan en el campo si el casco está completo. El HUD cuenta cuántos has usado durante la expedición.
- **F11:** alternar entre ventana y pantalla completa; la elección se guarda y el juego conserva la proporción 16:9.
- **Esc:** pausar o reanudar la expedición; también se pausa al cambiar a otra ventana. El mundo, las animaciones y el audio se congelan mientras la partida está en pausa. Si pausas durante un impulso, este se cancela, conserva su enfriamiento restante y la pausa muestra cuánto falta para recargar. La pausa mantiene visibles el botín en riesgo, el cobro previsto, las señales, los kits de reparación restantes y los ya usados, el progreso del contrato, la lista de chatarra recogida para completar la muestra, la racha actual, el avance hacia el siguiente bonus, el estado de la rotación de contratos y la dirección y distancia de la mina más cercana, además de la guía al kit de reparación si el casco está dañado. En la base o durante la pausa, **F5 / R3** activa o desactiva la sacudida de cámara. En la base, durante la pausa o en resultados, **F6 / L3** silencia o activa los efectos y **F7 / F8** baja o sube su volumen en pasos de 10 %; al llegar a 0 %, el juego indica que no hay salida audible. Durante la pausa o en resultados también puedes usar la cruceta izquierda/derecha. En la base, un sonido breve permite comprobar el nivel elegido. Los ajustes se guardan.
- **Q / E o cruceta izquierda / derecha en la base:** recorrer las próximas ofertas de contrato; un tono breve confirma la selección. **Enter:** iniciar la oferta seleccionada o volver a la base desde resultados. **Esc:** también vuelve a la base desde resultados.
- **1 / 2 / 3 / 4 / 5 / 6 en la base:** comprar capacidad (+6 huecos y +1 señal de botín por nivel), motor (+45 de velocidad y +110 de aceleración), batería (+20 s), blindaje (+1 casco), escáner (+40 u. de alcance, hasta 330) o condensador (−0,3 s de enfriamiento del impulso). Cada mejora tiene dos niveles.
- **Mando:** stick izquierdo para moverte; A para iniciar, asegurar la carga o confirmar; RB/R1 para impulso; Start para pausar; X/Y/B/LB y cruceta arriba/abajo para comprar mejoras; cruceta izquierda/derecha para elegir ofertas.

Las asignaciones de teclado y mando se agrupan en [game_input_bindings.gd](scripts/game_input_bindings.gd), para que ambos métodos compartan las mismas acciones de juego sin mezclar el mapeo con la lógica de expedición.

La chatarra se recoge al pasar cerca. Cada pieza y cada mina son escenas independientes con sus propias áreas y señales; la chatarra se distingue por silueta: círculo para turquesa, rombo para ámbar y triángulo para coral. Las piezas ámbar y coral muestran destellos orbitales. Cada expedición parte al azar de una de las dos balizas y ofrece los cinco contratos en una rotación aleatoria: no se repiten hasta completar el ciclo ni se repite el último al iniciar uno nuevo. Los objetivos son recoger ámbar, rescatar coral, alcanzar un valor de carga, extraer sin daños o volver en 55 segundos con al menos 30 créditos de carga. En la base, la consola anticipa los requisitos, el premio y la zona donde se concentra el botín del próximo contrato, y muestra la posición en el ciclo de cinco, qué contratos aseguraste y cuáles faltan para el bonus; durante la expedición y la pausa, la lista usa ▶ para el contrato en curso, ★ si ya está completo pero falta extraer y × si ha fallado; ✓ marca los asegurados y — los pendientes. Puedes recorrer hasta tres próximas ofertas en la base; la selección se guarda y su color identifica el tipo de contrato. Si aseguras los cinco contratos de una rotación, cobras 35 créditos extra; cuando queda la oferta final y ya aseguraste cuatro, la consola destaca ese bonus. El progreso parcial se reinicia al comenzar el ciclo siguiente. Al despegar, un aviso indica la baliza de salida, el objetivo y el premio del contrato. Si toca el contrato de ámbar, el campo reserva al menos las dos piezas necesarias en las ubicaciones más alejadas de las balizas. El contrato de coral reserva una pieza coral en la ubicación más profunda. El objetivo indica cuántas piezas ámbar o coral quedan en el campo y el HUD orienta hacia la pieza válida más cercana con rumbo y distancia; esas piezas llevan un anillo pulsante, que desaparece al cumplir el objetivo, y la guía sigue visible al pausar. Los contratos que exigen carga muestran el valor que aún queda disponible y orientan hacia la pieza recogible más cercana que quepa en la bodega y la destacan con un anillo dorado; si ninguna cabe, la guía indica los huecos libres y los que necesita la pieza más cercana, que se resalta con un anillo coral. Los contratos de ámbar y coral también marcan en coral su objetivo cuando no cabe en la bodega. El campo asegura suficiente botín para alcanzar su objetivo y, si hace falta, algunas piezas se convierten en coral. Los contratos de carga alta y coral favorecen las zonas profundas, mientras que los contratos limpio y rápido las acercan a las balizas. El HUD muestra el progreso y marca en rojo los contratos limpio o rápido fallidos y avisa una sola vez, con señal visual y sonora, cuando completas el objetivo; hay que extraer para cobrar el bonus. El contrato de ámbar paga 20 créditos, el de coral 24 y el rápido 28. Si recuperas turquesa, ámbar y coral en una misma expedición, recibes 12 créditos extra al extraer; el HUD muestra el avance, marca con ✓ los tipos ya recuperados y resalta con un anillo turquesa la pieza pendiente más cercana que quepa en la bodega, además de orientar hacia ella; si ninguna pieza pendiente cabe, resalta en coral la más cercana que requiere más huecos. El bonus se pierde si no aseguras la carga. Extraer convierte todo el botín de la expedición en créditos; perder el casco o el tiempo hace que se pierda el botín que aún llevabas. La pantalla de resultados desglosa la carga asegurada y el bonus del contrato, las piezas recogidas, los kits de reparación usados, el progreso del contrato, el casco, la duración y el tiempo restante; si la sonda es destruida, identifica si el golpe final fue de una mina o del dron. Al perder una expedición, muestra tanto el botín perdido como el acumulado durante la campaña; si estaban al alcance, desglosa los bonus de contrato, racha, ciclo o muestra que no se cobraron e indica la suma perdida. También señala el puesto si la extracción entra entre los tres mejores botines. En la base se muestran las salidas, extracciones, pérdidas, el valor de carga perdido, los bonus de contrato cobrados, las rotaciones completas de contratos, el total de piezas turquesa, ámbar y coral recogidas, los kits de reparación usados y los impactos recibidos incluso en expediciones fallidas, la racha actual y el récord de extracciones seguidas, además del récord de extracción más rápida con al menos 30 créditos de carga. Al extraer tres expediciones seguidas recibes 10 créditos extra; a partir de ahí el bonus aumenta 10 créditos cada dos extracciones, y el HUD indica cuánto falta para el siguiente. Perder una expedición reinicia la racha. El saldo, las mejoras, las estadísticas y los récords quedan guardados en `user://chatarra_save.json`.

Durante la expedición, la línea bajo el título indica en ocho direcciones la orientación y las unidades que faltan para entrar en el radio de extracción de la baliza más cercana, el nivel de profundidad y el cobro proyectado en riesgo, incluidos los bonus; también marca con ✓ el contrato listo para extraer y con × el contrato fallido; al llegar con carga, la baliza pulsa y un tono avisa que puedes asegurar con **E / A**; el aviso muestra el cobro previsto y la línea conserva el total con bonus pendientes. Si pulsas **E** antes de estar al alcance, el aviso repite la distancia que falta y la dirección. El HUD cuenta las señales de botín y los kits de reparación que siguen en el campo, orienta al kit más cercano cuando el casco está dañado y avisa cuando se agotan. La carga muestra también los estados «CASI LLENA» desde el 75 % y «LLENA» al alcanzar el límite, además de cambiar a ámbar y rojo; al cruzar el umbral del 75 %, suena y aparece un aviso único. Al llenarla, suena otro aviso, el HUD indica que hay que volver a una baliza y mantiene la indicación hasta extraer. Si una pieza grande no cabe aunque queden huecos, el aviso indica el espacio disponible y el que necesita; la pieza permanece en el campo. El casco pasa a ámbar al bajar a la mitad y a rojo cuando queda un punto; en ese estado, la sonda pulsa en coral y el aviso de impacto recuerda que otro golpe la destruirá. La guía de navegación también pasa a ámbar con riesgo elevado y a rojo ante peligro crítico de casco, mina, carga, contrato o tiempo.

La rareza del botín depende de la distancia a las balizas: las zonas profundas ofrecen más piezas raras y valiosas, pero exigen más tiempo lejos de una extracción segura y acercan a la sonda a las minas y al dron. El HUD avisa con dirección y distancia desde 250 unidades de una mina, ampliables hasta 330 con el escáner; la mina detectada más cercana se resalta con un anillo turquesa que pasa a coral y añade marcas diagonales al entrar en alcance crítico; al detonar, expande un destello de fragmentos; pierde la cruz y queda atenuada mientras está desarmada; se reactiva cuando la sonda sale de su radio. A 150 unidades la alerta pasa a crítica. Cada mina activa cada nivel sonoro una sola vez por expedición. Cuando quedan 20 segundos aparece y suena un aviso de tiempo crítico; al quedar 5, otra señal refuerza que hay que extraer ya. El dron entra desde el borde más alejado de la sonda y alterna entre fijar su posición actual y anticipar su trayectoria; cada ataque tiene un tono distinto y marcas propias (cardinales para el directo, diagonales para el anticipado), el HUD lo nombra y, durante la carga, el marcador delimita la zona aproximada de impacto y un aro se cierra hasta la embestida. Durante su recuperación, el dron se ilumina en turquesa y muestra un anillo de pulsos que señala la pausa entre ataques.

El contrato limpio requiere llegar con el casco intacto y cero impactos; el primer impacto lo marca como fallido y una reparación no borra el daño recibido. El sonido de recogida cambia ligeramente de tono según el tipo de chatarra; los kits de reparación usan un tono más grave y, si consumes el último mientras el casco sigue dañado, un aviso indica que ya no quedan kits. Las alertas de peligro tienen prioridad sobre los sonidos de recogida para que estos no las corten. Cuando quedan 10 segundos del contrato rápido, el aviso suena y el panel de estado se pone en rojo; al superar el plazo, aparece un aviso de fallo único. Si un contrato cumplido deja de serlo antes de extraer, el HUD muestra el nuevo estado y las balizas recuperan su color habitual. Con carga en riesgo brillan en coral y muestran una exclamación; cuando hay un bonus pendiente de contrato, racha, ciclo o muestra pasan a dorado con una marca de verificación, y mantienen esa señal durante la pausa. Sin carga ni bonus pendiente, vuelven a turquesa. Los resultados incluyen el número de impactos que redujeron el casco en esa expedición; la base muestra la tasa de extracción exitosa.

El panel de estado muestra el cobro previsto al extraer: la carga actual más los bonus de contrato, racha, ciclo y variedad que estén asegurados.

El siguiente ajuste de diseño debería centrarse en jugar varias expediciones seguidas y equilibrar la duración, la capacidad, el valor de cada pieza y la presión de los peligros.
