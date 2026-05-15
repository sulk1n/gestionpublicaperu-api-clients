# Power Query M templates · API Gestión Pública Perú

Templates listos para pegar en el **Editor avanzado** de Power BI Desktop o Excel.

## Archivos

| Archivo | Contenido |
|---|---|
| [`template.pq`](./template.pq) | 4 queries pre-armadas con tipado: serie anual, top sectores, departamentos, categoría × año |

## Cómo usar

1. Abrí Power BI Desktop (o Excel → Datos)
2. **Obtener datos → Consulta en blanco → Editor avanzado**
3. Copiá UNA de las 4 queries del template (entre los bloques `// === QUERY N ===`)
4. Pegá y nombrá la consulta como sugiere el comentario
5. Repetí para las otras 3 queries
6. Cuando pida credenciales: **Anónimo** a nivel del dominio `https://app.gestionpublicaperu.com.pe`
7. Cerrar y aplicar

## Refresh programado en Power BI Service

La API es pública sin autenticación. En Power BI Service:

- **Configuración del dataset → Credenciales del origen de datos → Anónimo**
- Sin gateway necesario
- Programá el refresh después de las **11:00 AM Lima** (los datos del año en curso se actualizan a las 10:45 AM)

## Caveats conocidos

Documentados en el header del template:
- Columna `DISPOSITIVO_LEGAL` rompe DuckDB → usar `SUBSTR(..., 1, 4000)`
- Default LIMIT del server es 1000 → pasar `limit: 9500` en el body si esperás más filas
