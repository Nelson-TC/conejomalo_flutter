# Contribuir

- Usa Flutter estable (ver `.metadata`).
- Ejecuta `flutter pub get` y `flutter analyze` antes de abrir PR.
- Sigue la estructura por features y separa UI/estado/repositorios.
- Cubre cambios en comportamiento con pequeñas pruebas manuales o unitarias cuando sea viable.
- Documenta flags `--dart-define` usados en builds de tu PR.

Convenciones:
- Nombres en español consistentes con el dominio (productos, categorías, pedidos).
- Evita dependencias web-only en código compartido (usa imports condicionales).
- Mantén los providers con estados inmutables y `copyWith`.
