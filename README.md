# Reproductor de repertorio

Reproductor de videos (archivos del computador o YouTube) con una cinta de acordes que corre sobre el video. Sirve para estudiar repertorio: marcas los cambios de acorde a mano y quedan guardados para practicar después.

**Abrir en línea:** https://eliseo20.github.io/reproductor-de-repertorio/

## Funciones
- Videos o audios del computador: «Abrir archivo», arrastrarlos al reproductor, o «Carpeta de videos» para agregar una carpeta completa a la lista (Chrome o Edge).
- Cinta de acordes: el acorde anterior a la izquierda, el actual al centro y el siguiente a la derecha, avanzando con el video.
- Modo Grabar: teclas 1–9 (paleta de acordes del tema) o escribir un acorde + Enter para marcar el segundo exacto, con compensación de reacción.
- Edición de marcas, deshacer (Ctrl+Z), mover todas.
- Bucle A-B, bucle en el acorde actual, entrada previa, velocidad 0,25×–2×, transponer.
- Lista de temas (repertorio) con repetir / pasar al siguiente. Exportar e importar JSON.

Los datos se guardan en el navegador (localStorage) de cada equipo. Usa Exportar/Importar para respaldarlos o moverlos.

## Carpeta Canciones
Con `Abrir reproductor.bat`, todo video o audio que pongas en la carpeta `Canciones` (junto a la app) aparece solo en la Lista de temas.

## Uso sin internet en Windows
Doble clic en `Abrir reproductor.bat` (abre un servidor local en http://localhost:8765). YouTube no reproduce videos si se abre `index.html` directamente con doble clic.
