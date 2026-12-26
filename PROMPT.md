# Prompt para Claude Code

Lo más fácil es pegar solo el enlace `https://github.com/juanjllou/madriguera-zima` en Claude Code. Estos son los pasos que él sigue; si prefieres, copia todo lo que está dentro del recuadro y pégalo tú.

```
Quiero instalar Madriguera en mi Mac: una app gratis y de código abierto que pone un animal en la muesca y me avisa cuando Claude Code trabaja, me necesita o termina. El código está en https://github.com/juanjllou/madriguera-zima

Hazlo paso a paso y explícame todo en palabras simples, porque no soy programador:

1. Revisa que tenga macOS 13 o más nuevo y las herramientas de Apple (xcode-select -p). Si faltan, corre xcode-select --install y espera a que yo termine de instalarlas.
2. Descarga el código de https://github.com/juanjllou/madriguera-zima/releases/latest/download/madriguera.zip y descomprímelo en mi carpeta de usuario: queda en ~/Madriguera. Si esa carpeta ya existe, pregúntame antes de tocarla.
3. Antes de compilar, lee el código y dime en pocas líneas qué hace, qué recibe de Claude Code, qué guarda y si manda algo a internet. Si ves algo raro, detente y dime.
4. Corre ./compilar.sh pruebas. Si algo falla, no sigas: muéstrame el error.
5. Corre ./compilar.sh instalar. Si ya tenía Madriguera, avísame antes: reemplaza la versión anterior.
6. Corre python3 conectar.py --ver y explícame qué archivo de ajustes de Claude Code va a cambiar. Cuando te diga que sí, corre python3 conectar.py. Guarda una copia del archivo antes de cambiarlo y no toca lo demás.
7. Dime dónde mirar: el animal está en la muesca y la app es una huella en la barra de menú, arriba a la derecha; no sale en el Dock. Pídeme que abra otra pestaña de Terminal, escriba claude y le pida algo corto. Confirma conmigo que se despertó y salió el reloj. Si no, usa la tabla "Si algo no funciona" del README.
8. Cuéntame que la primera vez que toque "Ir", macOS pregunta si Madriguera puede controlar Terminal: eso lo acepto yo.
9. Pregúntame si quiero cambiar el animal, el nombre o que hable en voz alta. Si digo que sí, sigue la parte "Hazla tuya" del README.

No uses sudo ni cambies ningún otro ajuste de mi Mac.
```
