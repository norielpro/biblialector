# Biblia Lector

Aplicación Android en Flutter para leer una Biblia en formato JSON mediante síntesis de voz local.

## Objetivo
- Voz masculina en español latinoamericano, buscando una pronunciación cercana al español cubano.
- Estilo grave, cálido y pausado.
- Lectura sin conexión después de instalar los recursos de voz.
- Navegación por libros, capítulos y versículos.
- Reanudar lectura, marcadores y controles de reproducción.

## Stack previsto
- Flutter / Dart para la aplicación.
- Sherpa-ONNX con modelos Piper/VITS para síntesis local en Android.
- JSON para el texto bíblico.
- Almacenamiento local para preferencias y progreso.

## Estado
Inicio del proyecto. La integración real del motor TTS y la selección del modelo de voz se validarán en Android antes de declarar la lectura offline como funcional.

## Importante sobre las voces
Piper ofrece voces españolas de distintas regiones (incluyendo México y Argentina), pero no se debe afirmar que exista una voz cubana nativa sin comprobarlo. Se evaluará una voz masculina latinoamericana mediante muestras reales y se ajustarán pausas y velocidad sin alterar el texto bíblico.

## Desarrollo
Requiere Flutter estable y Android SDK. Ejecutar:
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
``
