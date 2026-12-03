# Physics Sandbox 0.2

Laboratorio 2D de partículas y materiales para Android y escritorio. Hecho con Godot 4 y GDScript, pensado primero para teléfonos en horizontal. El mundo queda centrado y se adapta a pantallas panorámicas.

## Cómo jugar

- Gira el teléfono a horizontal; el proyecto fija la orientación en paisaje.
- Toca un material en la barra inferior y pinta/arrastra en el mundo.
- Usa + y − para cambiar el tamaño del pincel.
- PAUSA congela la simulación y RESET devuelve el escenario inicial.

## Materiales y reacciones

- Arena y tierra: caen por gravedad y se deslizan a los lados, formando pilas y taludes.
- Agua: cae y se extiende lateralmente.
- Lava: fluye, convierte el agua cercana en roca y puede fundir hielo o prender madera.
- Roca, madera e hielo: materiales sólidos estáticos.
- Fuego: sube, consume madera y se apaga con agua, dejando humo.
- Bomba: coloca una carga temporizada; explota, rompe terreno y puede encadenar otras bombas.
- Borrar: elimina materiales bajo el pincel.

La simulación es una cuadrícula celular, no un conjunto de sprites moviéndose. Se mantiene independiente del arte.

## Rendimiento móvil

- Cuadrícula de 192 × 74 celdas (14.208 celdas).
- Máximo de 20 pasos de simulación por segundo.
- Máximo de 15 actualizaciones de textura por segundo.
- Textura RGBA actualizada en bloque en lugar de miles de llamadas individuales a set_pixel.
- Renderizador GL Compatibility y límite de 30 FPS.

Esto reduce trabajo de CPU/GPU para teléfonos antiguos, pero el rendimiento real depende del dispositivo. No se ha medido en una gama concreta de teléfonos ni certificado todavía.

## Abrir en Godot

1. Instala Godot 4.5 estándar (no .NET).
2. Abre project.godot.
3. Ejecuta con F5 o abre scenes/main.tscn.
4. Se inicia con una pequeña colina de tierra/arena y un charco de agua.

## APK Android universal

El preset **Android Universal (ARMv7 + ARM64)** incluye armeabi-v7a (ARMv7) y arm64-v8a (ARM64).

GitHub Actions importa el proyecto, ejecuta una prueba headless, exporta la APK Debug, comprueba las dos ABI y publica el APK como artefacto durante 14 días. Consulta la pestaña Actions y el flujo **Build universal Android APK**. Para distribución release firmada debes usar tu propia clave y nunca subirla al repositorio.

## Límites conocidos

Esta es una sandbox jugable inicial, no un simulador físico exacto. Los sólidos no se fracturan por presión; los fluidos usan reglas celulares; no hay temperatura numérica, cuerpos rígidos articulados, guardado de mundos ni audio. La APK debe instalarse y probarse en teléfonos ARMv7 y ARM64 reales antes de darla por validada.

## Estructura

- assets/: icono y dos atlas de biomas validados.
- scenes/: escena principal.
- scripts/: HUD y simulación.
- tools/: exportación y validación estructural.
