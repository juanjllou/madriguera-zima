# Madriguera (piloto)

Tu animal vive en la muesca del Mac: duerme flotando, se despierta cuando Claude Code trabaja, levanta la mano cuando te necesita y avisa cuando termina.

- `./compilar.sh pruebas` corre las pruebas · `./compilar.sh instalar` compila e instala
- `python3 conectar.py` agrega los avisos a Claude Code · `--quitar` los quita · `--ver` no cambia nada
- Nombre, voz y animal: `~/Library/Application Support/Madriguera/` (`config.json` y la carpeta `animal` con `dormido`, `trabajando`, `llama`, `listo` y `error` en `.png`)
- Solo recibe el nombre de la carpeta y el estado. No recibe lo que escribes, ni archivos, ni comandos, y no usa internet.
