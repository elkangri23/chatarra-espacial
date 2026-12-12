# Estado del proyecto

**Revisión:** 12 de diciembre de 2026 · **Estado:** versión local completa y jugable; se puede iniciar desde Godot 4.3 o posterior.

## Resumen

Chatarra Espacial es un juego arcade 2D local para un jugador, hecho con Godot 4.3+ y GDScript. El ciclo principal implementa base, expedición, extracción, resultados, mejoras y guardado local; se puede iniciar otra salida conservando el progreso.

El alcance tomado de la especificación original es una versión local de escritorio, en español, con una arena y expediciones repetibles. El bucle arcade no necesita una pantalla final de campaña: contratos, mejoras y récords sostienen la repetición. Multijugador, mapas proceduralmente complejos, narrativa extensa y publicación en tiendas se excluyeron deliberadamente.

## Hecho

### Juego y controles

- Cuatro estados: base, expedición, pausa y resultados.
- Sonda con movimiento en ocho direcciones, aceleración, frenado y un impulso de evasión con enfriamiento.
- Controles de teclado y mando; ajustes de volumen, sonido, sacudida de cámara y pantalla completa.
- Pausa automática al perder el foco de la ventana, además de pausa manual.
- Confirmación de doble pulsación para abandonar una expedición.

### Expediciones y botín

- Arena 2D con dos balizas de extracción y un límite de tiempo.
- Tres tipos de chatarra con distinto valor y consumo de bodega: turquesa (5 créditos / 1 hueco), ámbar (12 / 2) y coral (28 / 3).
- Bodega inicial de 18 huecos y seis mejoras, cada una con dos niveles.
- Kits de reparación que restauran un punto de casco y no ocupan bodega.
- Generación de botín con rareza vinculada a la distancia de las balizas, posiciones espaciadas y despeje de minas cuando hay alternativas.
- Extracción manual: solo se asegura la carga al llegar a una baliza con chatarra a bordo.
- La carga no extraída se pierde al agotarse el tiempo, destruirse la sonda o abandonar la expedición; créditos y mejoras comprados se conservan.

### Objetivos y peligros

- Cinco contratos en ciclos sin repetición: recoger ámbar, rescatar coral, alcanzar una carga de valor, extraer sin impactos o extraer rápido con carga mínima.
- Bonus por contrato, por completar un ciclo de cinco contratos, por racha de extracciones y por recoger los tres tipos de chatarra.
- Seis minas con posiciones variables, separación entre amenazas y margen alrededor de las balizas.
- Dron perseguidor con avisos de radar, ataques directos y anticipados, cuenta atrás, recuperación y señales de impacto o esquiva.
- Escáner de minas, indicador de peligro, casco, alertas de tiempo y estimación conservadora de regreso.

### Progresión, guardado e información

- Créditos, mejoras, contratos, récords, estadísticas de campaña y preferencias guardados localmente.
- Guardado JSON con archivo temporal, validación y recuperación desde copia de respaldo; el récord nuevo de ritmo de recogida admite campañas guardadas anteriores.
- La validación del guardado acepta los números enteros que JSON devuelve como decimales y los normaliza al recuperar el ciclo de contratos.
- Muestreo de 40 campos por contrato: los objetivos de carga y las cantidades objetivo caben en la bodega inicial en todas las muestras.
- Carga del proyecto en Godot 4.3 sin errores de parseo y arranque de la escena principal en modo headless durante tres frames.
- Flujos aislados en headless: recogida por movimiento y colisión real; contrato cumplido, extraído y restaurado desde JSON; compra de mejora y derrota por tiempo. Mando y combate aún requieren prueba interactiva.
- Capturas revisadas a 1024 × 576 y 1280 × 720 en base, expedición, pausa y resultados; los textos caben en ambos tamaños y el panel de campaña se amplió y compactó.
- HUD en vuelo y pausa con bodega, valor en riesgo, tipos de botín restantes, kits, objetivos, amenazas, dirección/distancia a la baliza y ritmo de recogida.
- Resultados con carga utilizada, ritmo de créditos por minuto, impactos, esquivas, contrato y bonus cobrados o perdidos.
- La base muestra los récords de botín, extracción rápida y ritmo de recogida.
- README con descripción del juego, stack, instalación, controles, mecánicas y arquitectura.

## Revisión recomendada después de empezar a jugar

El alcance local está implementado: el juego abre, las expediciones se pueden completar o perder, la progresión persiste y la interfaz se ha revisado en los tamaños objetivo. Las siguientes comprobaciones sirven para ajustar la experiencia con feedback de partidas y dispositivos concretos; no bloquean el uso local.

### Siguiente iteración recomendada

1. **Jugar y ajustar el equilibrio.** Hacer varias expediciones con sondas nuevas y mejoradas. Un sondeo headless con piloto automático a velocidad 4× logró 4/4 extracciones rápidas con 30 CR. en unos 6 s, 3/3 con objetivo de 90 CR. en unos 9 s y 2/2 salidas de campo casi agotado en 49–55 s, llegando con casco 1 y dos impactos. Es solo una señal exploratoria, no sustituye partidas humanas. Revisar duración, capacidad, precios de mejoras, cantidad/valor de botín, frecuencia de reparación y presión de minas/dron; usar porcentaje de extracciones, carga por minuto, pérdidas e impactos, y ajustar si los datos lo justifican.
2. **Pasada de validación funcional.** Comprobar el flujo completo: inicio, contratos, recogida, bodega llena, reparación, extracción, derrota por tiempo y por casco, abandono, pausa/foco de ventana, compras, guardado y recuperación, mando, ventana completa y proporciones de pantalla. El repositorio no contiene actualmente una suite de pruebas automatizadas; la simulación headless no sustituye jugar esos flujos con controles y colisiones reales.

### Pulido según el objetivo de lanzamiento

- Confirmar si el estilo geométrico dibujado en las escenas es el arte final. El repositorio incluye cinco efectos de sonido WAV y no contiene música de fondo.
- Decidir si hacen falta reasignación de controles, opciones de accesibilidad o más idiomas; actualmente se usan asignaciones predefinidas y la interfaz está en español.
- Preparar exportaciones, licencia y créditos solo si más adelante se decide distribuirlo fuera del editor de Godot; no forman parte del objetivo local original.

## Fuera del alcance actual

No se han implementado multijugador, narrativa extensa, generación procedural compleja de mapas ni publicación en tiendas. El juego usa una sola arena con campos de botín y minas que cambian entre expediciones.

## Criterios de cierre de la versión local

- El proyecto se inicia desde Godot y la escena principal carga sin errores de parseo.
- Los flujos de recogida, contrato, extracción, guardado/recarga, mejora y derrota se comprobaron en una copia aislada.
- El HUD se revisó en 1024 × 576 y 1280 × 720 en base, expedición, pausa y resultados.
- El estilo visual geométrico y los efectos de sonido actuales forman la presentación de esta versión local.

Una partida humana sirve para decidir cambios subjetivos de ritmo, dificultad y presentación. El soporte de mando está implementado, aunque no se ha hecho una sesión de validación con un mando físico.

## Estructura y ejecución

- Motor: Godot 4.3 o posterior; lenguaje: GDScript.
- Punto de entrada: `project.godot` → `scenes/main.tscn`.
- Ejecución desde el editor: abre `project.godot` y usa **F5 / Ejecutar proyecto**.
- Progreso local: `user://chatarra_save.json`, dentro del directorio de datos de usuario de Godot.
- Para esta revisión se descargó Godot 4.3 portable en una carpeta temporal; no se instaló en el sistema ni se añadió al repositorio.
