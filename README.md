# Madriguera

Por [@soy.zima](https://www.instagram.com/soy.zima/).

Un animal que vive en la muesca de tu Mac y te cuenta en qué va Claude Code. Duerme flotando cuando no hay nada, se despierta con un reloj cuando Claude trabaja, levanta la mano cuando Claude te necesita y te muestra el pulgar cuando termina.

> **Antes de instalar:** Madriguera es un proyecto gratuito y experimental. Para funcionar agrega unos avisos a los ajustes de Claude Code. Lee [Seguridad y privacidad](#seguridad-y-privacidad).

| Ves | Qué pasa |
|---|---|
| Zima dormida en el agua | Claude no está haciendo nada |
| Zima despierta y un reloj | Claude está trabajando, y hace cuánto |
| **Te necesito** | Claude espera tu permiso o te hizo una pregunta |
| **¡Listo!** | Claude terminó una tarea de 20 segundos o más |
| **Algo falló** | Claude se detuvo por un error |

El botón **Ir** te lleva a la pestaña de Terminal donde está esa sesión. Si pasas el cursor por la muesca, ves todas las sesiones que tienes abiertas.

## Instalar con Claude Code

Copia este enlace, pégalo en Claude Code en tu Mac y presiona Enter. Nada más.

```
https://github.com/juanjllou/madriguera-zima
```

Él te pregunta si quieres instalarla, revisa el código contigo, la instala y la conecta. Tiene que ser [Claude Code](https://claude.com/product/claude-code): el chat normal de Claude no puede instalar apps.

### Para Claude Code

Si alguien te pasa solo este enlace, lo más probable es que quiera instalar Madriguera en su Mac y que no sepa programar. Pregúntale solo eso, en una frase y sin lista de opciones: si quiere que la instales. Si dice que sí, sigue los pasos de [PROMPT.md](https://raw.githubusercontent.com/juanjllou/madriguera-zima/main/PROMPT.md), uno por uno y con palabras simples, en su idioma.

## Instalar a mano

Necesitas macOS 13 o más nuevo, Claude Code y las herramientas de Apple (`xcode-select --install`). No hace falta Xcode.

```
curl -fL https://github.com/juanjllou/madriguera-zima/releases/latest/download/madriguera.zip -o /tmp/madriguera.zip
unzip -q /tmp/madriguera.zip -d ~
cd ~/Madriguera
./compilar.sh pruebas        # opcional: pruebas de la lógica
./compilar.sh instalar       # compila, copia a Aplicaciones y abre la app
python3 conectar.py --ver    # muestra qué archivo cambiaría, sin tocar nada
python3 conectar.py          # la conecta con Claude Code
```

La app no sale en el Dock: su ícono es una **huella** en la barra de menú, arriba a la derecha.

**Para que abra sola al encender el Mac:** Ajustes del Sistema › General › Ítems de inicio › **+** › Madriguera.

## Hazla tuya

No tiene que ser una nutria. Pon el animal, el personaje o la mascota que quieras.

Huella › **Cambiar animal, nombre y voz…** abre la carpeta de la app:

- **Tu animal:** crea ahí una carpeta `animal` con cinco imágenes PNG de fondo transparente: `dormido`, `trabajando`, `llama`, `listo` y `error`. Las que falten salen con Zima. Cuatro van de pie y de frente; `dormido` va acostado. [Cómo sacarlas de una foto, paso a paso](IMAGENES.md).
- **Su nombre y su voz:** en `config.json`. Empieza callada. Para que hable, pasa el cursor por la muesca y toca el parlante.
- **Desde cuándo avisa que terminó:** `minimo`, en segundos.

Cierra la app y ábrela otra vez para ver los cambios. O pídeselo a Claude Code con tus palabras: abre la carpeta `~/Madriguera` y dile, por ejemplo, "cambia la nutria por mi perro, aquí están las fotos".

## Si algo no funciona

| Qué pasa | Qué hacer |
|---|---|
| No se despierta | Revisa que la huella esté en la barra de menú y corre `python3 conectar.py`. Si dice "Ya estaba así", cierra Claude Code y ábrelo de nuevo |
| **Ir** abre Terminal, pero no la pestaña | Ajustes del Sistema › Privacidad y seguridad › Automatización › Madriguera › Terminal |
| **Ir** no encuentra la pestaña en VS Code u otro programa | Es normal: ahí solo trae el programa al frente |
| Usas otra carpeta de ajustes de Claude | `python3 conectar.py --archivo RUTA/settings.json` |
| No hay muesca en tu Mac | Sale igual, en el centro de la barra de menú |

## Seguridad y privacidad

- Claude Code le avisa a la app cada paso. De ese aviso solo pasan el nombre de la carpeta, el estado, el nombre de la herramienta y qué programa lo abrió. **No pasa lo que escribes, lo que Claude responde, tus archivos ni tus comandos.**
- No usa internet, no abre puertos y no guarda historial. No hay cuentas, publicidad ni estadísticas.
- `conectar.py` solo agrega sus avisos al archivo de ajustes de Claude Code y guarda una copia al lado antes de cambiarlo. Nunca responde por ti: los permisos los sigues dando tú en Claude.
- El único permiso que pide es controlar Terminal, la primera vez que tocas **Ir**. Si dices que no, trae Terminal al frente sin buscar la pestaña.
- Si la instalas o la cambias con Claude Code, lo que escribas y lo que Claude lea lo procesa Anthropic según [sus condiciones de privacidad](https://privacy.claude.com/en/articles/10023580-is-my-data-used-for-model-training).

## Límites conocidos

- La hemos probado con Claude Code en Terminal, en Macs con muesca, también el botón **Ir**. En otros programas y en Macs sin muesca debería funcionar, pero no lo hemos comprobado.
- No muestra el chat de la app de Claude ni trabajos automáticos sin ventana.
- Si usas otra app que también ocupa la muesca, una tapa a la otra.

## Desinstalar

1. `python3 ~/Madriguera/conectar.py --quitar`
2. Huella › **Cerrar Madriguera**, y borra la app de Aplicaciones.
3. Borra las carpetas `~/Library/Application Support/Madriguera` y `~/Madriguera`.

## Sin garantía

Madriguera se entrega "tal cual", sin garantías, en los términos de la [licencia MIT](LICENSE). Apple no la ha revisado ni notarizado: se compila en tu propio Mac. Nada de este aviso limita los derechos que la ley no permite limitar.

## Marcas y afiliación

Apple, Mac y macOS son marcas de Apple Inc. Claude y Claude Code son marcas de Anthropic. Se mencionan solo para explicar con qué funciona Madriguera, un proyecto independiente que no está afiliado, patrocinado ni avalado por esas empresas.

## Licencia

El código tiene licencia [MIT](LICENSE): puedes usarlo, cambiarlo y compartirlo conservando el aviso.

**Zima es aparte.** Su imagen (`recursos/animal/` y `recursos/Madriguera.icns`) viene incluida para que uses y compartas Madriguera, pero el personaje es de MyZima: no lo uses para representar otra marca, producto o cuenta. Si publicas tu propia versión, ponle tu propio personaje.
