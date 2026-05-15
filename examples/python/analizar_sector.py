"""
analizar_sector.py — Análisis completo de un sector del Gobierno Nacional.

Ejemplo: Sector 11 (Salud). Cambiá el SECTOR_CODIGO para analizar otro.

Para periodistas e investigadores: este script responde "¿cómo va Salud?" en
30 segundos sin necesidad de descargar el dataset crudo.

Ejecutar:
    pip install httpx polars
    python analizar_sector.py
"""
import httpx
import polars as pl
from quickstart import consultar

SECTOR_CODIGO = "11"   # 11: SALUD. Cambia a "10" (Educacion), "36" (Transportes), etc.


def serie_anual(sector: str) -> pl.DataFrame:
    """Serie 2013-presente: PIM, devengado y avance % por año."""
    sql = f"""
        SELECT
            anio,
            ROUND(SUM(MTO_PIM)    / 1e9, 2)  AS pim_mil_M,
            ROUND(SUM(DEVENGADO_) / 1e9, 2)  AS dev_mil_M,
            ROUND(SUM(DEVENGADO_) * 100
                / NULLIF(SUM(MTO_PIM), 0), 1) AS avance_pct
        FROM mef_historico
        WHERE SECTOR LIKE '{sector}%'
        GROUP BY anio
        ORDER BY anio
    """
    return consultar(sql)


def top_pliegos(sector: str, anio: int) -> pl.DataFrame:
    """Top 10 pliegos del sector en el año especificado."""
    sql = f"""
        SELECT
            PLIEGO,
            ROUND(SUM(MTO_PIM)    / 1e9, 2)  AS pim_mil_M,
            ROUND(SUM(DEVENGADO_) / 1e9, 2)  AS dev_mil_M,
            ROUND(SUM(DEVENGADO_) * 100
                / NULLIF(SUM(MTO_PIM), 0), 1) AS avance_pct
        FROM mef_historico
        WHERE SECTOR LIKE '{sector}%'
          AND anio = {anio}
        GROUP BY PLIEGO
        ORDER BY pim_mil_M DESC
        LIMIT 10
    """
    return consultar(sql)


def split_corriente_capital(sector: str) -> pl.DataFrame:
    """Split por categoría de gasto (corriente vs. capital vs. deuda) por año."""
    sql = f"""
        SELECT
            anio,
            CATEGORIA_GASTO              AS categoria,
            ROUND(SUM(MTO_PIM) / 1e9, 2) AS pim_mil_M
        FROM mef_historico
        WHERE SECTOR LIKE '{sector}%'
          AND CATEGORIA_GASTO IS NOT NULL
        GROUP BY anio, CATEGORIA_GASTO
        ORDER BY anio, categoria
    """
    return consultar(sql)


def main() -> None:
    print(f"\n=== Analisis del SECTOR {SECTOR_CODIGO} ===\n")

    print("1) Serie anual 2013-2026:")
    s = serie_anual(SECTOR_CODIGO)
    print(s)

    print(f"\n2) Top 10 pliegos del sector en {s['anio'].max()}:")
    t = top_pliegos(SECTOR_CODIGO, s["anio"].max())
    print(t)

    print(f"\n3) Split corriente / capital / deuda:")
    c = split_corriente_capital(SECTOR_CODIGO)
    print(c)

    # Guardamos como Excel para abrirlo desde la oficina
    with pl.Config(set_tbl_rows=50):
        s.write_excel("serie_anual.xlsx")
        t.write_excel("top_pliegos.xlsx")
        c.write_excel("split_categoria.xlsx")

    print("\nArchivos Excel guardados: serie_anual.xlsx, top_pliegos.xlsx, split_categoria.xlsx")
    print("\nPara comparar tu sector con la nacion:")
    print("    df_nacion = consultar('SELECT anio, SUM(DEVENGADO_)/1e9 AS dev FROM mef_historico GROUP BY anio')")


if __name__ == "__main__":
    main()
