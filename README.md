# Physics Sandbox 0.1

Laboratorio 2D de partículas y materiales para Android y escritorio. Construido con Godot 4 y GDScript.

El terreno suelto se simula como una cuadrícula celular: la arena y la tierra caen, se deslizan y forman montones; los líquidos caen y se expanden lateralmente. No son sprites que se mueven como bloques rígidos.

## Incluido en esta versión

- Simulación granular de arena y tierra con gravedad, deslizamiento diagonal y acumulación.
- Agua y lava con caída y propagación lateral.
- Reacción de contacto agua/lava que convierte ambos materiales en roca.
- Materiales estáticos: roca, madera y hielo.
- Límites de roca, pausa, reinicio y tamaño de pincel.
- HUD táctil horizontal: seleccionar materiales y pintar arrastrando con dedo o ratón.
- Dos atlas de sprites incluidos en el repositorio (bioma helado y bioma volcánico); el paquete gráfico completo queda preparado para integrarse en siguientes versiones.
- Preset Android universal que incluye armeabi-v7a (ARMv7) y arm64-v8a (ARM64).

## Abrir y ejecutar

1. Instala Godot 4.4 o posterior (versión estándar, no .NET).
2. Abre project.godot en Godot.
3. Ejecuta el proyecto con F5 o lanza scenes/main.tscn.
4. Usa el HUD inferior para elegir un material; toca y arrastra en el área central para depositarlo.

## Exportar APK universal

El preset se llama Android Universal (ARMv7 + ARM64). Para compilarlo localmente:

1. Instala las plantillas de exportación de la misma versión de Godot.
2. Configura OpenJDK 17 y Android SDK en Editor Settings.
3. Abre Project → Export y selecciona el preset Android.
4. Exporta un APK Debug para pruebas, o ejecuta tools/export_android.sh desde un entorno correctamente configurado.

Salida prevista: build/PhysicsSandbox-universal.apk.

No se incluye una APK compilada en este commit. El entorno de preparación no tiene instalado Godot, las plantillas Android ni Android SDK; por ello no se pudo compilar ni probar en un dispositivo real. El proyecto sí incluye el preset de ambas arquitecturas.

Para distribución final, genera y protege tu propia clave de firma release. No subas keystores ni contraseñas al repositorio.

## Límites conocidos de 0.1

- La simulación es celular y determinista por pasos; no es un solver físico continuo de alta fidelidad.
- Roca, madera y hielo son sólidos estáticos en esta iteración.
- Aún no hay cuerpos rígidos acoplados, presión hidrostática, transferencia térmica, combustión, explosiones, guardado de mundos ni audio.
- La resolución actual es 240 × 109 celdas, con pasos de simulación de hasta 30 Hz. El rendimiento final debe medirse en los teléfonos ARM de destino.

## Estructura

- assets/: icono y atlas gráficos.
- scenes/: escena principal.
- scripts/: HUD y simulación granular.
- tools/: script de exportación Android y comprobación de estructura.

El código está en el repositorio bajo la licencia incluida en LICENSE. Los atlas gráficos son recursos estáticos; la simulación dinámica se dibuja por código.
