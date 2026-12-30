# Modelo de voz inicial

## Candidato seleccionado para la primera prueba

- Modelo: `es_MX-ald-medium`
- Idioma/variante: español de México (latinoamericano)
- Voz: masculina
- Tamaño del modelo ONNX: aproximadamente 63.2 MB
- Configuración: archivo `.onnx.json` pequeño adicional
- Licencia del modelo: MIT según el catálogo de Piper.

Archivos del modelo:
- [Modelo ONNX](https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_MX/ald/medium/es_MX-ald-medium.onnx)
- [Configuración JSON](https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_MX/ald/medium/es_MX-ald-medium.onnx.json)
- [Ficha del modelo](https://huggingface.co/rhasspy/piper-voices/tree/main/es/es_MX/ald/medium)

## Por qué este modelo

El catálogo público de Piper incluye español de México y Argentina, pero no una voz cubana específica. La voz mexicana masculina es un candidato latinoamericano razonable para probar primero; no debe presentarse como acento cubano auténtico.

La selección final se hará escuchando una muestra de texto bíblico en un teléfono Android y comprobando pronunciación, timbre, naturalidad y rendimiento. Se priorizará un ritmo pausado mediante los parámetros de síntesis, sin modificar el texto bíblico.

## Integración prevista

La app usará Sherpa-ONNX para ejecutar el modelo localmente. El modelo se descargará una sola vez y se guardará en almacenamiento privado de la aplicación. La lectura posterior no necesitará Internet.
