# Estado del proyecto

**Revisión:** 12 de diciembre de 2026 · **Estado:** ciclo jugable implementado; falta una pasada de equilibrio, validación y cierre de distribución.

## Resumen

Chatarra Espacial es un juego arcade 2D local para un jugador, hecho con Godot 4.3+ y GDScript. El proyecto ya permite iniciar expediciones, recoger y extraer botín, fallar o abandonar una salida, comprar mejoras y continuar una campaña guardada. No es solo un prototipo de movimiento; el ciclo principal de juego está implementado.

Esta revisión asume como objetivo una versión local de escritorio, en español, con una arena y expediciones repetibles. La plataforma exacta de exportación y si el juego tendrá un final de campaña siguen sin decidirse.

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
- HUD en vuelo y pausa con bodega, valor en riesgo, tipos de botín restantes, kits, objetivos, amenazas, dirección/distancia a la baliza y ritmo de recogida.
- Resultados con carga utilizada, ritmo de créditos por minuto, impactos, esquivas, contrato y bonus cobrados o perdidos.
- La base muestra los récords de botín, extracción rápida y ritmo de recogida.
- README con descripción del juego, stack, instalación, controles, mecánicas y arquitectura.

## Pendiente para cerrar una versión local

### Prioridad alta

1. **Jugar y ajustar el equilibrio.** Hacer varias expediciones con sondas nuevas y mejoradas. Revisar duración, capacidad, precios de mejoras, cantidad/valor de botín, frecuencia de reparación y presión de minas/dron. Usar el porcentaje de extracciones, carga por minuto, pérdidas e impactos ya registrados como señales; no cambiar cifras solo por intuición.
2. **Pasada de validación funcional.** Comprobar el flujo completo: inicio, contratos, recogida, bodega llena, reparación, extracción, derrota por tiempo y por casco, abandono, pausa/foco de ventana, compras, guardado y recuperación, mando, ventana completa y proporciones de pantalla. El repositorio no contiene actualmente una suite de pruebas automatizadas y esta revisión no ejecutó el juego.
3. **Cerrar el alcance del final.** La campaña puede repetir ciclos indefinidamente; no hay una pantalla final de victoria ni un objetivo de campaña que cierre la partida. Decidir si esa estructura arcade infinita es el diseño final o si hace falta una meta y un cierre.
4. **Elegir y preparar la distribución.** El proyecto se abre desde Godot; no hay compilación distribuible ni `export_presets.cfg` versionado (está excluido por `.gitignore`). Elegir Windows u otras plataformas y generar/verificar las exportaciones con las plantillas correspondientes de Godot.

### Pulido según el objetivo de lanzamiento

- Confirmar si el estilo geométrico dibujado en las escenas es el arte final. El repositorio incluye cinco efectos de sonido WAV y no contiene música de fondo.
- Decidir si hacen falta reasignación de controles, opciones de accesibilidad o más idiomas; actualmente se usan asignaciones predefinidas y la interfaz está en español.
- Añadir licencia del proyecto y créditos de recursos antes de distribuirlo públicamente; no hay un archivo `LICENSE` en el repositorio.
- Revisar la interfaz en los tamaños mínimo y máximo previstos y en los estados con más información para asegurarse de que ningún texto del HUD quede cortado.

## Fuera del alcance actual

No se han implementado multijugador, narrativa extensa, generación procedural compleja de mapas ni publicación en tiendas. El juego usa una sola arena con campos de botín y minas que cambian entre expediciones.

## Definición sugerida de terminado

- La plataforma objetivo y la decisión sobre el final de campaña están documentadas.
- Los flujos de juego de la pasada funcional se completan sin bloqueos ni pérdida inesperada del guardado.
- Las cifras de economía y dificultad se ajustan tras varias partidas y la tasa de extracción/resultados son razonables para el ritmo deseado.
- El HUD se lee en las resoluciones acordadas y se decide si arte y audio necesitan más contenido.
- Si se busca distribuir una aplicación, existe una exportación reproducible para cada plataforma elegida y están resueltos licencia y créditos.

## Estructura y ejecución

- Motor: Godot 4.3 o posterior; lenguaje: GDScript.
- Punto de entrada: `project.godot` → `scenes/main.tscn`.
- Ejecución desde el editor: abre `project.godot` y usa **F5 / Ejecutar proyecto**.
- Progreso local: `user://chatarra_save.json`, dentro del directorio de datos de usuario de Godot.
