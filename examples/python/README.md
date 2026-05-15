# Ejemplos Python · API Gestión Pública Perú

Cliente minimalista en Python (httpx + Polars) para consultar el histórico presupuestal MEF.

## Instalación

```bash
pip install -r requirements.txt
```

## Ejemplos disponibles

| Archivo | Qué hace |
|---|---|
| [`quickstart.py`](./quickstart.py) | Consulta básica: serie anual nacional PIM vs Devengado |
| [`analizar_sector.py`](./analizar_sector.py) | Análisis completo de un sector: serie + top pliegos + split categoría |

## Ejecución

```bash
python quickstart.py          # ~3 segundos, imprime serie 2013-2026
python analizar_sector.py     # ~5 segundos, genera 3 archivos Excel
```

## Por qué Polars y no Pandas

- **10-100× más rápido** en queries de varias millones de filas
- **Tipado fuerte**: detecta errores antes
- **API más limpia**: expresiones encadenables tipo SQL
- **Lazy evaluation**: optimiza el plan antes de ejecutar

Para queries que devuelven <1000 filas (el caso típico de esta API agregada), pandas también funciona — pero ya que estamos sobre DuckDB en backend, Polars en cliente cierra el círculo columnar.

## Migrar de Pandas

```python
# Pandas
import pandas as pd
df = pd.DataFrame(resp.json()["filas"])
df.groupby("anio")["pim_mil_M"].sum()

# Polars
import polars as pl
df = pl.DataFrame(resp.json()["filas"])
df.group_by("anio").agg(pl.col("pim_mil_M").sum())
```

## Manejar errores comunes

```python
import httpx

try:
    resp = httpx.post(API_URL, json={"sql": "..."}, timeout=60)
    resp.raise_for_status()
    data = resp.json()
    if "filas" not in data:
        print(f"Error del API: {data.get('detail', data)}")
except httpx.HTTPStatusError as e:
    if e.response.status_code == 429:
        print("Rate limit: 30 queries/min/IP. Esperá 60s.")
    elif e.response.status_code == 400:
        print(f"SQL inválido: {e.response.json().get('detail')}")
    elif e.response.status_code == 504:
        print("Query demasiado pesada. Agregá WHERE o GROUP BY.")
    else:
        raise
```

## Caveats del API

- **Cap default**: 1000 filas. Pasá `limit: 9500` en el body para subir a 10000.
- **Columna `DISPOSITIVO_LEGAL`**: rompe DuckDB en `SELECT`. Workaround:
  ```sql
  SUBSTR(DISPOSITIVO_LEGAL, 1, 4000) AS DISPOSITIVO_LEGAL
  ```
- **Rate limit**: 30 queries/min/IP solo en `/query`. Los GET (`/serie`, `/top-sectores`, `/dimensions`) no tienen límite.
