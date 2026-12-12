# Chatarra espacial

**Chatarra espacial** es un juego arcade 2D local para una persona. Pilotas una sonda por un campo de chatarra orbital, recoges piezas, evitas minas y un dron perseguidor y decides cuándo volver a una baliza para asegurar lo que llevas. Cada salida combina exploración, supervivencia y riesgo: la carga no extraída se pierde si se acaba el tiempo, se destruye la sonda o abandonas la misión.

El proyecto sirve como juego de escritorio jugable y como código de referencia para estudiar un ciclo arcade en Godot: movimiento con inercia, colisiones, objetos recogibles, enemigos, contratos, economía, HUD y guardado local.

## Alcance y objetivo

La versión incluida es una campaña arcade repetible, en español y para un solo jugador. No tiene un final narrativo: los contratos, las mejoras, los récords y las estadísticas invitan a jugar nuevas expediciones.

Incluye una arena 2D, dos balizas, chatarra y reparaciones generadas para cada salida, peligros, cinco tipos de contrato, progresión entre misiones y controles de teclado o mando compatible con Godot. Está pensada para ejecutarse localmente desde el editor de Godot; el repositorio no incluye exportaciones binarias.

Quedan fuera del alcance: multijugador, servicios en línea, cuentas, campaña narrativa, niveles complejos generados proceduralmente, reasignación de controles, localización a otros idiomas y publicación en tiendas. El campo y las posiciones de botín y minas cambian entre salidas, pero se juega en una sola arena. La presentación usa formas dibujadas en Godot y efectos de sonido; no incluye música.

## Stack y decisiones de diseño

- **Motor:** Godot Engine 4.3 o posterior.
- **Lenguaje:** GDScript; no hay extensiones C#, plugins ni dependencias de terceros.
- **Juego:** 2D cenital, resolución de diseño de 1280 × 720, proporción 16:9 y renderizador GL Compatibility. La ventana mínima configurada es 1024 × 576.
- **Arquitectura:** `main.gd` coordina los estados y las reglas de campaña; sonda, botín, balizas, minas, dron y campos son escenas o scripts separados.
- **Entrada:** las acciones se configuran en `game_input_bindings.gd` para teclado y mando estándar. Los controles no se pueden reasignar desde el juego.
- **Persistencia:** JSON en el directorio de datos de usuario de Godot, con escritura temporal, validación y copia de respaldo. No se usa nube ni servidor.
- **Audio y arte:** cinco efectos WAV locales; los elementos visuales se dibujan en las escenas y scripts del proyecto.

Se eligió un alcance pequeño y local para que el ciclo de explorar, arriesgar la carga, extraer y mejorar la sonda funcione sin servicios externos ni pasos de compilación. La aleatoriedad cambia la distribución del botín y las minas, no crea mapas nuevos.

## Ciclo de juego

1. En la **base**, consulta saldo, estadísticas y hasta tres ofertas de contrato. Elige una y empieza la salida.
2. En la **expedición**, mueve la sonda, recoge chatarra y kits de reparación, y sigue el HUD para localizar botín, amenazas y balizas.
3. Decide cuánto riesgo asumir. Las zonas más alejadas tienden a contener piezas mejores, pero requieren un viaje de vuelta más largo.
4. Llega a una baliza con carga y pulsa **E / A** para extraer. La carga y los bonus se convierten en créditos solo cuando se aseguran.
5. En **resultados**, revisa el contrato, los créditos, las pérdidas y las estadísticas. Vuelve a la base, compra mejoras y comienza otra salida.

La expedición empieza junto a una de las dos balizas. El HUD muestra rumbo y distancia de regreso, tiempo restante, casco, carga, valor en riesgo, botín que aún queda en el campo, contrato, reparaciones y señales de peligro. Cuando queda poco tiempo, ofrece una estimación conservadora del regreso.

## Mecánicas y funcionalidad

### Chatarra, bodega y extracción

| Pieza | Valor al extraer | Espacio |
| --- | ---: | ---: |
| Turquesa | 5 CR | 1 hueco |
| Ámbar | 12 CR | 2 huecos |
| Coral | 28 CR | 3 huecos |

La bodega inicial tiene 18 huecos. Una pieza que no cabe permanece en el campo. La rareza aumenta en zonas más profundas. El HUD y la pausa muestran carga, valor en riesgo, piezas recogidas y disponibles, kits, dirección a la baliza y ritmo de recogida.

Para extraer debes estar dentro del radio de una baliza y tener carga. Puedes volver antes de completar el contrato y asegurar la carga que tengas. El tiempo inicial es de 100 segundos. La carga no asegurada se pierde por agotamiento del tiempo, destrucción del casco o abandono; los créditos ya cobrados y las mejoras compradas se conservan.

### Contratos y bonus

La base presenta hasta tres ofertas tomadas de un ciclo de cinco contratos que no se repiten dentro del ciclo. Se escoge uno por expedición:

| Contrato | Objetivo | Premio al extraer |
| --- | --- | ---: |
| Ámbar | Recoger 2 piezas ámbar | 20 CR |
| Coral | Recoger 1 pieza coral | 24 CR |
| Carga alta | Extraer al menos 60 CR en chatarra | 18 CR |
| Limpio | Extraer al menos 30 CR sin impactos y con el casco intacto | 18 CR |
| Rápido | Extraer al menos 30 CR antes o al llegar a 55 s | 28 CR |

Completar los cinco contratos del ciclo da 35 CR adicionales. Extraer los tres tipos de chatarra en una salida da 12 CR. Las extracciones seguidas también pueden generar bonus de racha. Los premios se cobran al asegurar la carga; cumplir el objetivo sin extraer no paga el contrato.

### Supervivencia y amenazas

- La sonda empieza con 3 puntos de casco. Las minas y el dron pueden causar impactos; con el casco a cero se pierde la carga no extraída.
- Un kit repara 1 punto de casco, no ocupa bodega y solo se recoge si el casco está dañado. Una reparación no borra los impactos recibidos y, por tanto, no recupera un contrato limpio.
- El impulso desplaza rápidamente la sonda y da una breve ventana de evasión. Tiene enfriamiento; el condensador lo reduce.
- Las minas cambian de posición entre expediciones. El escáner aumenta la distancia de aviso.
- El dron avisa por radar antes de entrar y alterna embestidas hacia la posición actual y hacia la trayectoria prevista. El HUD comunica preparación, impacto y recuperación.
- Indicadores de dirección, alertas visuales y sonoras, casco, sacudida opcional de cámara y aviso de regreso ayudan a anticipar el peligro.

### Mejoras de la sonda

Cada mejora tiene dos niveles. La base muestra el precio vigente y confirma el efecto al comprarla.

| Mejora | Efecto por nivel | Precio nivel 1 / 2 |
| --- | --- | ---: |
| Bodega | +6 huecos y una señal adicional de botín | 25 / 45 CR |
| Motor | +45 velocidad y +110 aceleración | 35 / 60 CR |
| Batería | +20 s de expedición | 30 / 50 CR |
| Blindaje | +1 punto de casco | 40 / 70 CR |
| Escáner | +40 unidades de alcance de aviso de minas | 30 / 55 CR |
| Condensador | −0,3 s de enfriamiento del impulso | 35 / 60 CR |

### Progreso, estadísticas y opciones

Se guardan créditos, niveles de mejora, ciclo y ofertas de contrato, contratos asegurados, mejores botines, extracciones rápidas, récord de ritmo de recogida, rachas, salidas, pérdidas, carga perdida, impactos, reparaciones y evasiones. También se recuerdan volumen, efectos de sonido, sacudida de cámara y modo de pantalla.

La base muestra estadísticas de campaña. Los resultados incluyen duración, carga y bonus cobrados o perdidos, porcentaje de bodega utilizada, impactos, evasiones y ritmo de créditos por minuto. El guardado intenta recuperar una copia de respaldo si el archivo principal está dañado.

El juego tiene cuatro estados: **base**, **expedición**, **pausa** y **resultados**. La pausa congela la expedición y muestra el estado de riesgo; además, la ventana pausa automáticamente si pierde el foco. Abandonar durante la pausa requiere una doble pulsación para evitar una salida accidental.

## Controles

### Teclado

| Acción | Teclas |
| --- | --- |
| Mover la sonda | WASD o flechas |
| Impulso de evasión | Espacio |
| Extraer en una baliza | E |
| Empezar, confirmar o volver desde resultados | Enter |
| Elegir oferta anterior / siguiente en la base | Q / E |
| Comprar mejoras en la base | 1–6, según el orden de la tabla anterior |
| Pausar o reanudar | Esc |
| Abandonar desde pausa | Retroceso dos veces seguidas |
| Activar/desactivar sacudida | F5 |
| Activar/desactivar efectos de sonido | F6 |
| Bajar / subir volumen | F7 / F8, en pasos de 10 % |
| Alternar ventana / pantalla completa | F11 |

Una tecla distinta de Retroceso cancela la confirmación de abandono. La carga y los bonus no asegurados se pierden al abandonar.

### Mando

- Stick izquierdo o cruceta: mover.
- RB / R1: impulso de evasión.
- A: iniciar o confirmar en base/resultados; extraer en una baliza.
- Start: pausar o reanudar.
- Cruceta izquierda / derecha: cambiar oferta en la base; bajar/subir volumen en pausa y resultados.
- X, Y, B y LB: comprar bodega, motor, batería y blindaje.
- Cruceta arriba / abajo: comprar escáner y condensador.
- Pulsar stick derecho / izquierdo: activar/desactivar sacudida / sonido.
- En pausa, pulsar B dos veces seguidas: confirmar abandono.

Los nombres RB/R1 y botones corresponden a convenciones de mandos compatibles con el mapeo de Godot; el etiquetado físico puede variar según el dispositivo.

## Instalación y arranque

### Desde el editor de Godot

1. Instala Godot 4.3 o posterior desde [godotengine.org](https://godotengine.org/download/). No hace falta instalar .NET, paquetes ni plugins.
2. Clona el repositorio y entra en su carpeta:

   ```bash
   git clone https://github.com/elkangri23/chatarra-espacial.git
   cd chatarra-espacial
   ```

3. En el administrador de proyectos de Godot, pulsa **Importar**, selecciona `project.godot` y abre el proyecto. La primera apertura importa los recursos.
4. Pulsa **F5 / Ejecutar proyecto** para iniciar el juego en la base. **F6** ejecuta solo la escena abierta en el editor, útil para desarrollar escenas individuales.

### Desde la terminal

Con el ejecutable de Godot accesible como `godot` (o `godot4`, según el sistema), desde la raíz del repositorio:

```bash
godot --path .
```

En Windows también puedes indicar la ruta del ejecutable:

```powershell
& "C:\ruta\a\Godot_v4.3-stable_win64.exe" --path .
```

No hay un paso de compilación: el motor carga `project.godot`, cuya escena de entrada es `scenes/main.tscn`.

## Cómo comprobar la funcionalidad

### Comprobación rápida de carga

Desde la raíz del proyecto, ejecuta Godot sin ventana durante unos frames:

```bash
godot --headless --path . --quit-after 3
```

Un cierre con código de salida 0 y sin errores de parseo confirma que Godot puede cargar el proyecto y la escena de entrada. Esta comprobación rápida **no** sustituye jugar: no valida el manejo, el mando ni la presentación de la ventana.

### Comprobación manual de una partida

1. Arranca el proyecto y confirma que aparece la **base**, con saldo, estadísticas, ofertas y mejoras.
2. Cambia la oferta con **Q / E** y empieza con **Enter**. En la expedición, verifica que WASD/flechas mueven la sonda y que Espacio activa el impulso.
3. Recoge chatarra por contacto. Comprueba en el HUD el tipo, valor y espacio ocupado; intenta recoger una pieza que no quepa si llenas la bodega.
4. Vuelve siguiendo la dirección/distancia de la baliza y pulsa **E** dentro de su radio con carga. Debe aparecer el resultado y cobrarse carga y bonus que correspondan.
5. Pulsa **Enter** para volver a la base. Compra una mejora asequible y verifica el nivel y su efecto. Cierra y vuelve a abrir el proyecto para comprobar que créditos, mejora y contrato se conservan.
6. Comprueba **Esc** para pausar/reanudar, **F5/F6/F7/F8** para las opciones y **F11** para el modo de pantalla. Los ajustes deben mantenerse al reiniciar.
7. En una salida de prueba, deja que se agote el tiempo o abandona desde pausa con Retroceso dos veces. El resultado debe marcar la carga como perdida y mantener los créditos y mejoras que ya estaban asegurados.
8. Si dispones de un mando, repite movimiento, impulso, selección de oferta, pausa y extracción. El soporte está implementado, pero conviene validar cada modelo físico.

La prueba de derrota descarta deliberadamente la carga de esa expedición; hazla después de haber comprobado una extracción y el guardado. El repositorio no incluye una suite de pruebas automatizadas. Para el historial de comprobaciones y tareas recomendadas, consulta [Estado del proyecto](docs/ESTADO_DEL_PROYECTO.md).

## Guardado local

El archivo de progreso es `user://chatarra_save.json`; también pueden aparecer `chatarra_save.tmp` durante la escritura y `chatarra_save.bak` como respaldo. `user://` apunta al directorio de datos de usuario que Godot asigna al proyecto y al sistema operativo. No se guarda dentro del repositorio. Copia ese archivo si quieres respaldar la campaña.

## Estructura del repositorio

```text
project.godot              Configuración, resolución y escena de entrada
scenes/
  main.tscn                 Base, HUD y composición del juego
  player.tscn               Sonda del jugador
  scrap_pickup.tscn         Chatarra y kits de reparación
  extraction_beacon.tscn    Balizas
  mine_hazard.tscn          Mina
  scrap_drone.tscn          Dron perseguidor
  loot_field.tscn           Generador de recogibles
  hazard_field.tscn         Campo de peligros
scripts/
  main.gd                   Estados, contratos, HUD, progreso y guardado
  player.gd                 Movimiento, aceleración, impulso y frenado
  scrap_pickup.gd           Tipos y comportamiento de recogibles
  extraction_beacon.gd      Radio y señalización de extracción
  mine_hazard.gd            Comportamiento de minas
  scrap_drone.gd            Entrada, persecución y ataques
  loot_field.gd             Distribución y selección de botín
  hazard_field.gd           Distribución y avisos de amenazas
  space_field.gd            Fondo del campo espacial
  game_input_bindings.gd    Mapeos predeterminados de teclado y mando
assets/audio/                Efectos WAV incluidos
docs/ESTADO_DEL_PROYECTO.md  Implementación, validaciones y mejoras recomendadas
```

## Estado

La versión local es jugable de principio a fin y conserva la progresión entre expediciones. El README describe el alcance implementado; las partidas humanas posteriores pueden orientar ajustes opcionales de equilibrio, dificultad o presentación. No hay exportaciones compiladas para distribuir: abre el proyecto con Godot y ejecútalo desde el editor o la terminal.
