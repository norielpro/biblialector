# Voz neuronal sin conexión

## Voz integrada

- Modelo: `vits-piper-es_MX-ald-medium` (Piper, ejecutado con Sherpa-ONNX).
- Voz: masculina, español latinoamericano (`es-419`). No es una voz cubana específica.
- Frecuencia de salida: 22.050 Hz.
- Licencia del modelo: MIT.
- El modelo, los tokens y `espeak-ng-data` se empaquetan dentro del APK mediante GitHub Actions. La aplicación los extrae una sola vez al almacenamiento privado y después sintetiza y reproduce los capítulos sin conexión.

## Compilación

El workflow descarga el paquete oficial de Sherpa-ONNX, lo empaqueta como `assets/tts/model.zip` antes de `flutter pub get` y lo incluye en el APK. El archivo comprimido no se guarda en Git para evitar añadir decenas de megabytes al repositorio.

## Uso

Abre un capítulo y toca el botón de reproducción del panel inferior para escuchar el capítulo completo. La síntesis se ejecuta en un isolate para no bloquear la interfaz. El botón de detener interrumpe la reproducción.

## Fuentes del modelo y motor

- [Ficha Sherpa-ONNX del modelo español](https://k2-fsa.github.io/sherpa/onnx/tts/all/Spanish/vits-piper-es_MX-ald-medium.html)
- [Paquete del modelo](https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/vits-piper-es_MX-ald-medium.tar.bz2)
- [Sherpa-ONNX Flutter](https://pub.dev/packages/sherpa_onnx)
- [Voces Piper](https://github.com/rhasspy/piper)

La calidad, pronunciación y velocidad deben validarse escuchando el APK en un teléfono Android real.
