# Cuaderno canónico único en haku-os/haku

Para evitar cuadernos dispersos y documentación desactualizada, `haku-os/haku` (publicado en `https://haku.25asab015.workers.dev`) pasa a ser el único **Cuaderno canónico** de toda la estación de trabajo, cubriendo tanto `haku-os` como `kaku-app`.

## Considered Options

- **Mantener un vault separado por organización (`haku-os` y `kaku-app`)**: descartada porque fragmenta la documentación de una misma máquina y multiplica sitios y cuadernos obsoletos.

## Consequences

- Los **Memos** cronológicos viven en `vault/memos/` y siguen `docs/memos.md`.
- Los **Runbooks** de arquitectura y las **Notas** para máquina limpia viven en `vault/notes/` y crecen orgánicamente con **MOCs**, sin fijar por adelantado una jerarquía rígida de carpetas.
- Como este repositorio es público, solo enlaza repositorios y recursos públicos; ningún enlace ni referencia apunta a repositorios privados ni inventarios internos.
