# Chatarra espacial

**Chatarra espacial** es un juego 2D de exploración, supervivencia y extracción desarrollado con Godot. Pilotas una sonda por un campo de restos orbitales, recoges piezas y decides cuánto tiempo seguir buscando antes de volver a una baliza. El botín solo se convierte en créditos cuando consigues extraerlo: si se acaba el tiempo o pierdes el casco, pierdes la carga que aún no habías asegurado.

El proyecto contiene un ciclo de juego completo: expedición, extracción, resultados, mejoras en la base y una nueva salida con progreso persistente. Está pensado como un juego independiente en desarrollo y como un proyecto práctico de sistemas 2D en Godot.

## En pocas palabras

- **Género:** arcade 2D de exploración y extracción con riesgo y recompensa.
- **Perspectiva:** vista cenital, controles directos y sesiones cortas.
- **Objetivo de cada salida:** conseguir botín, cumplir el contrato y regresar a una de las balizas.
- **Qué se arriesga:** la chatarra y sus bonus mientras siga a bordo.
- **Qué se conserva:** créditos y mejoras ya compradas.

## Tecnología

- **Motor:** Godot Engine 4.3 o posterior.
- **Lenguaje:** GDScript.
- **Presentación:** juego 2D con resolución de diseño de 1280 × 720 y proporción 16:9.
- **Renderizador:** Compatibility / GL Compatibility.
- **Audio:** efectos de sonido WAV incluidos en el repositorio.
- **Guardado:** archivo JSON local en el directorio de datos de usuario de Godot.
- **Dependencias externas:** no necesita paquetes, plugins ni servicios adicionales.

## Cómo instalar y ejecutar

1. Instala Godot 4.3 o una versión posterior desde [godotengine.org](https://godotengine.org/download/).
2. Clona el repositorio o descarga el código fuente:

   ```bash
   git clone https://github.com/elkangri23/chatarra-espacial.git
   cd chatarra-espacial
   ```

3. Abre Godot y selecciona **Importar** (o **Importar proyecto**).
4. Elige el archivo `project.godot` de la carpeta del proyecto y ábrelo.
5. Pulsa **F5 / Ejecutar proyecto** para iniciar la escena principal. **F6** ejecuta la escena que tengas abierta en el editor.

No hace falta compilar ni instalar dependencias. También puedes abrir `project.godot` directamente si tu sistema tiene Godot asociado a ese tipo de archivo. El juego admite teclado y mando compatible con Godot.

## Cómo se juega

1. **Elige una oferta** en la base y comienza la expedición. Hay hasta tres contratos disponibles para escoger.
2. **Recorre el campo** y recoge chatarra. Las piezas de mayor valor ocupan más espacio en la bodega.
3. **Vigila el casco, el tiempo y los peligros.** El HUD indica el rumbo y la distancia a la baliza, las amenazas cercanas, la carga y el valor que llevas en riesgo.
4. **Decide cuándo regresar.** Acércate a una baliza y pulsa **E / A** con carga a bordo para asegurarla. Cuanto más explores, más botín puedes reunir, pero también puedes perderlo.
5. **Usa los créditos en la base** para comprar mejoras y afrontar otra salida con mejores posibilidades.

La expedición comienza junto a una de las dos balizas. El HUD te orienta hacia la baliza más cercana y calcula una estimación conservadora del tiempo de regreso cuando el cronómetro empieza a apretar.

## Controles

### Teclado

| Acción | Teclas |
| --- | --- |
| Mover la sonda | **WASD** o **flechas** |
| Impulso de evasión | **Espacio** |
| Extraer en una baliza | **E** |
| Pausar o reanudar | **Esc** |
| Iniciar una salida o volver desde resultados | **Enter** |
| Elegir otra oferta en la base | **Q / E** |
| Comprar mejoras en la base | **1–6** |
| Alternar sacudida de cámara | **F5** |
| Silenciar o activar efectos de sonido | **F6** |
| Bajar o subir volumen | **F7 / F8** |
| Alternar ventana y pantalla completa | **F11** |
| Abandonar durante la pausa | **Retroceso** dos veces |

Al pausar, pulsa **Retroceso** dos veces seguidas para confirmar el abandono; otra tecla cancela la confirmación. Abandonar cuenta como una expedición perdida y deja atrás la carga y los bonus no asegurados.

### Mando

- **Stick izquierdo** o **cruceta:** mover la sonda.
- **RB / R1:** impulso de evasión.
- **A:** iniciar, extraer o confirmar, según la pantalla.
- **Start:** pausar o reanudar.
- **X, Y, B y LB:** comprar capacidad, motor, batería y blindaje en la base.
- **Cruceta arriba / abajo:** comprar escáner o condensador.
- **Cruceta izquierda / derecha:** recorrer ofertas en la base y ajustar el volumen durante la pausa.
- **Pulsar el stick derecho / izquierdo:** alternar sacudida de cámara / sonido.

## Mecánicas del juego

### Chatarra y bodega

Hay tres tipos de chatarra. Cada pieza concede créditos al extraer y ocupa espacio de carga:

| Tipo | Valor | Espacio |
| --- | ---: | ---: |
| Turquesa | 5 créditos | 1 hueco |
| Ámbar | 12 créditos | 2 huecos |
| Coral | 28 créditos | 3 huecos |

La bodega inicial tiene **18 huecos**. Una pieza que no cabe permanece en el campo; el HUD indica cuántos huecos tienes libres y cuántos necesita. Llenar la bodega es una señal para considerar el regreso, aunque todavía quede tiempo.

Durante la expedición y la pausa, el panel muestra cuántas piezas turquesa, ámbar y coral siguen disponibles, además de los kits de reparación. Así puedes ver si queda en el campo el tipo de botín que necesitas para un contrato o para completar la muestra de tres piezas.

El valor y la rareza dependen de la distancia a las balizas: las zonas profundas tienden a ofrecer mejor botín y también alejan de una extracción segura. El campo se distribuye evitando las minas siempre que sea posible.

### Extracción y riesgo

Las balizas son los puntos donde se asegura la carga. Debes estar dentro de su radio y llevar chatarra para poder extraer. El cobro previsto suma la carga y los bonus disponibles.

El HUD calcula durante el vuelo y la pausa los créditos de chatarra recogidos por minuto y avisa si el ritmo supera tu récord. Al volver a la base puedes consultar la marca guardada. Es una referencia para valorar cómo está rindiendo la expedición; el valor puede cambiar al recoger más piezas.

Cada expedición dura **100 segundos** al inicio. Si se agota el tiempo o el casco llega a cero, la salida termina y se pierde la carga no asegurada. El saldo y las mejoras de la campaña no se pierden por fallar una expedición.

### Casco, reparación y evasión

- Las minas y el dron dañan el casco. Los impactos reducen la integridad y pueden destruir la sonda.
- Los kits de reparación aparecen ocasionalmente. Cada uno restaura **1 punto de casco**, no ocupa bodega y solo se recoge si el casco está dañado.
- El impulso desplaza rápidamente la sonda y concede una ventana breve de evasión. Tiene enfriamiento; el HUD muestra cuándo está listo.
- El contrato limpio requiere llegar con el casco intacto y sin impactos: una reparación restaura casco, pero no borra los golpes recibidos.

### Amenazas

- **Minas:** cambian de posición entre expediciones, se pueden detectar con el escáner y avisan con dirección y distancia. Su alerta se vuelve crítica al acercarse.
- **Dron perseguidor:** el radar avisa antes de su entrada. El dron alterna entre ataques dirigidos a tu posición y ataques que anticipan tu movimiento; el HUD muestra el tipo de embestida y su cuenta atrás. Cambiar de rumbo o usar el impulso ayuda a esquivarlo.
- **Señales de peligro:** avisos visuales y sonoros, indicadores de dirección, sacudida de cámara e indicadores en el HUD comunican impactos, ataques y tiempo crítico. Las alertas importantes tienen prioridad sobre sonidos rutinarios.

### Contratos y bonus

Cada salida ofrece uno de cinco contratos. Los contratos conseguidos se aseguran al extraer:

- **Ámbar:** recupera 2 piezas ámbar.
- **Coral:** recupera 1 pieza coral.
- **Carga alta:** asegura 60 créditos de carga.
- **Limpio:** extrae sin impactos, con el casco intacto y al menos 30 créditos de carga.
- **Rápido:** extrae antes de 55 segundos con al menos 30 créditos de carga.

Los contratos de ámbar, coral y rápido ofrecen premios específicos; los otros dos pagan el premio estándar. El HUD orienta hacia los objetivos y marca cuando están completos o han fallado. Los contratos rotan en ciclos de cinco sin repetirse dentro del mismo ciclo; completar un ciclo otorga **35 créditos** adicionales.

También puedes obtener **12 créditos** por recuperar los tres tipos de chatarra en una misma expedición. Las extracciones seguidas generan un bonus de racha, que aumenta al mantenerla. Estos bonus solo se cobran al asegurar la carga.

### Base, mejoras y progreso

Los créditos permiten comprar hasta dos niveles de cada mejora:

- **Bodega:** +6 huecos y una señal adicional de botín por nivel.
- **Motor:** +45 de velocidad y +110 de aceleración por nivel.
- **Batería:** +20 segundos por nivel.
- **Blindaje:** +1 punto de casco por nivel.
- **Escáner:** +40 unidades de alcance de detección por nivel.
- **Condensador:** reduce 0,3 segundos el enfriamiento del impulso por nivel.

La campaña guarda créditos, mejoras, contratos, récords, estadísticas y preferencias. Se conservan las mejores extracciones, el récord de ritmo de recogida, las salidas y sus resultados, las pérdidas, los impactos, las reparaciones y las evasiones. El récord de ritmo solo se actualiza al extraer con éxito. Los ajustes de sonido, sacudida de cámara y pantalla completa también se recuerdan.

El progreso se guarda como `user://chatarra_save.json`. Godot ubica `user://` en el directorio de datos de la aplicación para cada sistema operativo. El guardado usa archivos temporales y una copia de respaldo para poder recuperarse ante un archivo dañado.

## Pantallas y flujo

El juego pasa por cuatro estados:

1. **Base:** saldo, estadísticas, ofertas de contrato y mejoras.
2. **Expedición:** exploración en tiempo real, objetivos, carga y amenazas.
3. **Pausa:** resumen del riesgo, progreso, navegación y opciones de sonido.
4. **Resultados:** créditos asegurados o perdidos, bonus, contrato, duración e impactos de la salida. El resumen también muestra qué porcentaje de la bodega ocupaste y el ritmo de recogida en créditos por minuto para comparar expediciones.

## Estructura del proyecto

```text
project.godot
scenes/
  main.tscn                 Escena principal y composición del juego
  player.tscn               Sonda del jugador
  scrap_pickup.tscn         Chatarra y kits de reparación
  extraction_beacon.tscn    Balizas de extracción
  mine_hazard.tscn          Mina
  scrap_drone.tscn          Dron perseguidor
  loot_field.tscn           Campo de objetos recogibles
  hazard_field.tscn         Campo de peligros
scripts/
  main.gd                   Flujo de expediciones, HUD, contratos y campaña
  player.gd                 Movimiento e impulso
  scrap_pickup.gd           Tipos, valores y señales de recogida
  extraction_beacon.gd      Radio y señalización de extracción
  mine_hazard.gd            Comportamiento de las minas
  scrap_drone.gd            Entrada, persecución y ataques del dron
  loot_field.gd             Generación y selección de botín
  hazard_field.gd           Generación y detección de peligros
  space_field.gd            Fondo del campo espacial
  game_input_bindings.gd    Asignaciones iniciales de teclado y mando
assets/audio/                Efectos de sonido WAV
```

## Desarrollo

Las acciones de teclado y mando se agrupan en `scripts/game_input_bindings.gd`. Los principales elementos de juego son escenas independientes para facilitar su ajuste y evolución. El punto de entrada está definido en `project.godot` y apunta a `scenes/main.tscn`.

Consulta [el estado del proyecto](docs/ESTADO_DEL_PROYECTO.md) para ver qué está implementado y qué mejoras se recomiendan para una siguiente iteración.

La versión local es jugable de principio a fin y conserva la progresión entre expediciones. Las partidas humanas posteriores pueden orientar ajustes opcionales del equilibrio; consulta [el estado del proyecto](docs/ESTADO_DEL_PROYECTO.md) para el detalle de lo implementado y las mejoras recomendadas.
