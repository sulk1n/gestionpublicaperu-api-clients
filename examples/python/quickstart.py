"""
quickstart.py — Conectar al API de Gestión Pública Perú y traer 14 años de
historia presupuestal nacional como DataFrame Polars.

Ejecutar:
    pip install httpx polars
    python quickstart.py
"""
import httpx
import polars as pl

API_URL = "https://app.gestionpublicaperu.com.pe/api/insights/query"


def consultar(sql: str, limit: int = 9500) -> pl.DataFrame:
    """
    Envía un query SQL al endpoint público y devuelve un DataFrame Polars.

    Args:
        sql: SQL DuckDB SELECT-only sobre la vista `mef_historico`.
        limit: cap de filas (default 9500 — máximo permitido 10000).
    """
    resp = httpx.post(
        API_URL,
        json={"sql": sql, "limit": limit},
        headers={"Content-Type": "application/json"},
        timeout=60,
    )
    resp.raise_for_status()
    data = resp.json()
    if "filas" not in data:
        raise RuntimeError(f"API devolvió error: {data}")
    return pl.DataFrame(data["filas"])


def main() -> None:
    # Pregunta: ¿cómo ha evolucionado el PIM nacional vs. su ejecución (devengado)?
    sql = """
        SELECT
            anio,
            ROUND(SUM(MTO_PIM)    / 1e9, 1)               AS pim_mil_M,
            ROUND(SUM(DEVENGADO_) / 1e9, 1)               AS dev_mil_M,
            ROUND(SUM(DEVENGADO_) * 100
                / NULLIF(SUM(MTO_PIM), 0), 1)             AS avance_pct
        FROM mef_historico
        GROUP BY anio
        ORDER BY anio
    """
    df = consultar(sql)

    print("Serie anual nacional 2013-2026:")
    print(df)

    print("\nResumen estadistico:")
    print(df.describe())

    # Guardar como parquet para análisis offline
    df.write_parquet("serie_anual_nacional.parquet")
    print("\nGuardado: serie_anual_nacional.parquet")


if __name__ == "__main__":
    main()
