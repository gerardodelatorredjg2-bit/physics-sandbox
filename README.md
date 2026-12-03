# Physics Sandbox 0.3 — Low-end Android profile

Laboratorio 2D de partículas y materiales para Android y escritorio. Godot 4, controles táctiles y orientación horizontal.

## Cómo jugar

- Gira el teléfono a horizontal; el proyecto fija la orientación en paisaje.
- Selecciona un material en la barra inferior y toca/arrastra en el mundo.
- Usa + y − para cambiar el tamaño del pincel.
- PAUSA congela la simulación y RESET reinicia el escenario.

## Materiales y reacciones

- Arena y tierra: caen por gravedad y se deslizan a los lados.
- Agua: cae y se extiende lateralmente.
- Lava: convierte el agua cercana en roca y puede fundir hielo o prender madera.
- Roca, madera e hielo: materiales sólidos.
- Fuego: sube, consume madera y se apaga con agua, dejando humo.
- Bomba: carga temporizada con explosión y reacciones en cadena.
- Borrar: elimina materiales bajo el pincel.

## Perfil de rendimiento para teléfonos antiguos

- Cuadrícula de 128 × 48 celdas (6.144 celdas, frente a las 14.208 anteriores).
- Simulación limitada a 12 pasos por segundo, sin bucles de recuperación que provoquen picos de CPU.
- Textura actualizada a 8 veces por segundo.
- Renderizado de la cuadrícula a doble resolución interna con patrones pixel art de 2 × 2 por material.
- Límite de 30 FPS y GL Compatibility.
- HUD con atlas de 10 iconos pixel art, sin animaciones pesadas. Los botones HIELO y LAVA reutilizan sprites reales de los dos atlas de bioma 128×128 ya existentes; los otros materiales usan el atlas SVG ligero.

El objetivo es reducir considerablemente la carga en teléfonos modestos; el rendimiento real debe confirmarse en el dispositivo. No se ha ejecutado una medición de FPS en el J7 Prime.

## APK Android universal

El preset Android Universal (ARMv7 + ARM64) mantiene las arquitecturas armeabi-v7a y arm64-v8a. GitHub Actions importa el proyecto, ejecuta una prueba headless, exporta la APK y verifica ambas arquitecturas.

## Límites conocidos

Esta es una sandbox ligera, no un simulador físico exacto. Los sólidos no se fracturan por presión; los fluidos usan reglas celulares; no hay temperatura numérica, cuerpos rígidos articulados, guardado de mundos ni audio.
