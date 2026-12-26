# Pon tu propio animal

Necesitas cinco imágenes del mismo animal. Con una buena foto y un programa que cree imágenes con IA las sacas en unos minutos.

| Archivo | Cuándo sale | Pose |
|---|---|---|
| `llama.png` | Claude te necesita | de pie, con una pata arriba |
| `trabajando.png` | Claude trabaja | de pie, con un computador |
| `listo.png` | Terminó | de pie, con el pulgar arriba |
| `error.png` | Algo falló | de pie, con las patas en la cara |
| `dormido.png` | No hay nada | acostado de lado, cabeza a la izquierda |

## 1. Crea la primera

Sube la foto de tu animal a un programa que cree imágenes a partir de otra y pega esto. Está en inglés porque así lo probamos:

```
Photorealistic studio photo of the same animal as in the reference photo: same fur colors, same ears, same eyes, wearing a mustard yellow knitted hoodie. It stands upright on its hind legs, facing the camera, full body visible from ears to feet, one front paw raised high as if raising a hand to ask a question, calm attentive face. Flat solid chroma green background (#00a848), no floor, no shadow, no text, no other objects. Even soft light, sharp fur, centered, generous margin around the body. Vertical 3:4.
```

¿Prefieres un personaje inventado? Cambia "the same animal as in the reference photo…" por su descripción.

## 2. Crea las otras cuatro

Usa la primera imagen como referencia, no la foto: así las cinco se parecen. Pega este texto y al final agrega la pose:

```
Same individual animal as in the reference image: same fur, same ears, same mustard yellow knitted hoodie. Photorealistic studio photo, flat solid chroma green background (#00a848), no floor, no shadow, no text. Even soft light, sharp fur, generous margin.
```

- **trabajando:** `Standing upright facing the camera, full body, both front paws typing on a small open silver laptop that it holds at belly height, focused happy face looking slightly down. Vertical 3:4.`
- **listo:** `Standing upright facing the camera, full body, one front paw raised in a thumbs-up gesture, proud joyful face, mouth slightly open. Vertical 3:4.`
- **error:** `Standing upright facing the camera, full body, both front paws on its cheeks, surprised worried face, ears lifted, mouth in a small o. Vertical 3:4.`
- **dormido:** `Lying flat on its back asleep, side view, whole body horizontal, head on the left, eyes closed, front paws resting on its chest, peaceful. Horizontal 16:9.`

## 3. Quítales el fondo y ponlas

Guarda las cinco en una carpeta con esos nombres. Abre Claude Code en `~/Madriguera` y dile:

```
En la carpeta ____ están las cinco imágenes de mi animal. Quítales el fondo con arte/recortar.swift y ponlas en Madriguera.
```

Lo hace en tu mismo Mac, sin subirlas a ningún lado. Quitar el fondo necesita macOS 14 o más nuevo. Si tu Mac tiene macOS 13, pide las imágenes ya con fondo transparente.

### Para Claude Code

1. Por cada imagen: `swift arte/recortar.swift FOTO ~/Library/Application\ Support/Madriguera/animal/NOMBRE.png ALTO`. El alto es 800, y 260 para `dormido`. Crea antes la carpeta `animal`.
2. Revisa las cinco: animal completo, sin borde verde y sin partes cortadas.
3. Cierra Madriguera desde la huella y ábrela otra vez. Dibujos de muestra: `/Applications/Madriguera.app/Contents/MacOS/Madriguera --fotos CARPETA`.
4. Si falta alguna, sale Zima en ese estado: dilo.
