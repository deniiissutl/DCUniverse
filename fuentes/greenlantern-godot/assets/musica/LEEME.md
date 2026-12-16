# Música y ambientes

- `provisional/`: placeholders sintetizados (`python herramientas/generar_audio.py capas`).
- Música definitiva: `assets/musica/<tema>/<sección>_<capa>.ogg`, por ejemplo
  `combate/a_ritmo.ogg` o `korugar/principal_base.ogg`. Al abrir el proyecto en el editor
  se importan y el juego los usa en lugar de los provisionales, sin tocar código.
- Temas, secciones y capas: `scripts/audio/mapa_musical.gd`. Diseño y prompts:
  `docs/BANDA_SONORA.md`.
