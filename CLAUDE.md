# Madriguera: instrucciones para Claude Code

Quien abre esta carpeta casi siempre es una persona que no programa. Habla en su idioma, con palabras simples, y explica cada paso antes de hacerlo.

- **Instalar:** sigue los pasos de `PROMPT.md`.
- **Algo falla:** usa la tabla "Si algo no funciona" de `README.md`.
- **Cambiar el animal, el nombre o la voz:** usa la parte "Hazla tuya" de `README.md`. Va en `~/Library/Application Support/Madriguera/`, no en el código, para que no se pierda al actualizar.
- **Poner su propio animal:** sigue `IMAGENES.md`. `swift arte/recortar.swift foto.jpg animal/listo.png 800` quita el fondo en este mismo Mac (macOS 14 o más nuevo).
- **Cambiar el código:** haz el cambio más pequeño posible, corre `./compilar.sh pruebas` y luego `./compilar.sh instalar`.
- `aviso` nunca debe mandar lo que la persona escribe, archivos ni comandos, ni responder permisos por ella.
- Antes de cambiar los ajustes de Claude Code, muéstrale qué cambia (`conectar.py --ver`) y espera su sí.
- No uses `sudo` ni cambies otros ajustes del Mac.
