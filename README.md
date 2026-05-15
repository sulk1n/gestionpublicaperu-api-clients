# gestionpublicaperu-api-clients

Cliente libraries y ejemplos de uso para la **API pública del gasto del Estado peruano** de [Gestión Pública Perú](https://gestionpublicaperu.com.pe).

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Documentación](https://img.shields.io/badge/docs-gestionpublicaperu.com.pe%2Fapi-blue)](https://gestionpublicaperu.com.pe/api)
[![Swagger UI](https://img.shields.io/badge/swagger-interactivo-orange)](https://app.gestionpublicaperu.com.pe/api/insights/docs)

> Acceso programático a **32 millones de filas históricas** (2013–presente) del SIAF/MEF — sin autenticación, sin paywall, con SQL DuckDB libre.

---

## ¿Qué es esto?

Una capa de bien público sobre los Datos Abiertos del Ministerio de Economía y Finanzas del Perú (MEF). Si querés:

- **Analizar el gasto presupuestal** de cualquier pliego nacional o regional
- **Comparar ejecución** entre sectores, regiones o años
- **Detectar anomalías** de subejecución crónica
- **Construir tu propio dashboard** sobre data oficial verificable

…entonces este repositorio te ahorra el trabajo de reinventar la cliente.

## Endpoints disponibles

| Endpoint | Verbo | Descripción |
|---|---|---|
| `/api/insights/schema` | GET | 137 columnas + tipos + ejemplos |
| `/api/insights/dimensions` | GET | Valores válidos (sectores, pliegos, niveles, etc.) |
| `/api/insights/serie` | GET | Serie anual sin SQL (filtros simples) |
| `/api/insights/top-sectores` | GET | Top sectores por PIM |
| `/api/insights/query` | POST | SQL libre (DuckDB SELECT-only · 30 req/min/IP) |
| `/api/insights/_health` | GET | Estado del servicio + métricas agregadas |
| `/mcp` | POST | Server MCP para Claude Desktop / Cursor / Windsurf |

**Base URL**: `https://app.gestionpublicaperu.com.pe`
**Documentación interactiva (Swagger UI)**: [`/api/insights/docs`](https://app.gestionpublicaperu.com.pe/api/insights/docs)
**Especificación OpenAPI**: [`openapi.yaml`](./openapi.yaml) en este repo

## Quickstart por lenguaje

### Python (con Polars)

```bash
pip install httpx polars
```

```python
import httpx
import polars as pl

resp = httpx.post(
    "https://app.gestionpublicaperu.com.pe/api/insights/query",
    json={
        "sql": """
            SELECT anio,
                   ROUND(SUM(MTO_PIM)/1e9, 1)  AS pim_mil_M,
                   ROUND(SUM(DEVENGADO_)*100
                       / NULLIF(SUM(MTO_PIM), 0), 1)  AS avance_pct
            FROM mef_historico
            WHERE PLIEGO LIKE '011%'
            GROUP BY anio
            ORDER BY anio
        """,
        "limit": 9500,
    },
)
df = pl.DataFrame(resp.json()["filas"])
print(df)
```

Ver más en [`examples/python/`](./examples/python/).

### JavaScript / Node

```bash
npm install
node examples/javascript/quickstart.js
```

Ver más en [`examples/javascript/`](./examples/javascript/).

### Power Query M (Excel / Power BI)

Pegá el contenido de [`examples/powerquery/template.pq`](./examples/powerquery/template.pq) en el **Editor avanzado** de Power BI Desktop o Excel.

### Claude Desktop / Cursor (MCP)

```json
{
  "mcpServers": {
    "gestion-publica-peru": {
      "url": "https://app.gestionpublicaperu.com.pe/mcp"
    }
  }
}
```

Pegá esto en tu `claude_desktop_config.json` y reiniciá Claude Desktop. Las 6 herramientas MCP quedan disponibles automáticamente.

## Cobertura del dataset

- **Período**: 2013–2026 (14 años continuos, sin huecos)
- **Granularidad**: a nivel de partida presupuestal individual (137 columnas)
- **Fuente primaria**: [Datos Abiertos MEF](https://datosabiertos.gob.pe/dataset/conjunto-de-datos-del-presupuesto-publico-del-ministerio-de-economía-y-finanzas)
- **Actualización**: diaria a las 10:45 AM Lima

## Limitaciones conocidas del API

1. **Rate limit**: 30 consultas/min por IP solo en `/api/insights/query`. Los GET endpoints son libres.
2. **Cap de filas**: por defecto 1000 filas por consulta. Pasá `limit: 9500` en el body para subirlo hasta 10000.
3. **Columna `DISPOSITIVO_LEGAL`**: bug temporal de DuckDB ("PlainSkip not implemented"). Workaround: `SUBSTR(DISPOSITIVO_LEGAL, 1, 4000) AS DISPOSITIVO_LEGAL`.

## Cómo citar

Si usás estos datos en notas, papers o reportes, te pedimos atribuir:

> Fuente: Gestión Pública Perú — gestionpublicaperu.com.pe · Datos primarios del MEF.

Detalle completo en [`docs/how-to-cite.md`](./docs/how-to-cite.md).

## Reportar problemas

- **Bug del API**: abrir issue en este repo
- **Pregunta de uso o apoyo a investigación**: `soporte@gestionpublicaperu.com.pe` (respondemos en <48 h a periodistas e investigadores)

## Licencia

Este repositorio (clientes y ejemplos) está bajo licencia [MIT](./LICENSE).

Los datos subyacentes son del **dominio público del Estado Peruano** conforme a la Ley N° 27806 de Transparencia y Acceso a la Información Pública. Atribución sugerida descrita en [`docs/how-to-cite.md`](./docs/how-to-cite.md).

---

**Más información sobre el proyecto**:
- 🌐 Sitio principal: [gestionpublicaperu.com.pe](https://gestionpublicaperu.com.pe)
- 📊 Hub de datos abiertos: [gestionpublicaperu.com.pe/abierto](https://gestionpublicaperu.com.pe/abierto)
- 📰 Para periodismo, OSC e investigación: [gestionpublicaperu.com.pe/para-periodistas-osc](https://gestionpublicaperu.com.pe/para-periodistas-osc)
- 🩺 Estado del servicio (live): [gestionpublicaperu.com.pe/status](https://gestionpublicaperu.com.pe/status)
