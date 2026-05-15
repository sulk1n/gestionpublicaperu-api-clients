// ============================================================================
// Template Power BI / Excel · Gestión Pública Perú
// API: https://app.gestionpublicaperu.com.pe/api/insights/
// Docs: https://gestionpublicaperu.com.pe/api
//
// Cómo usarlo:
//   1. Abrí Power BI Desktop (o Excel · Datos)
//   2. Obtener datos → Consulta en blanco → Editor avanzado
//   3. Pegá UNA de las 4 queries de abajo (entre los bloques // === ... ===)
//   4. Repetí para las otras 3 (Nueva consulta → Consulta en blanco)
//   5. Cuando te pida credenciales: ANÓNIMO a nivel del dominio
//      "https://app.gestionpublicaperu.com.pe"
//   6. Cerrar y aplicar
//
// Rate limit: 30 queries/min/IP en /query. Los demás endpoints sin límite.
// Refresh programado: Power BI Service acepta sin gateway (origen público).
// ----------------------------------------------------------------------------
// ⚠️ HEADS-UP si modificás estas queries para traer más data del API:
//
//   1) DISPOSITIVO_LEGAL rompe con "PlainSkip not implemented" si la incluís
//      en un SELECT directo (bug temporal del backend DuckDB sobre parquets
//      con encoding PLAIN). Workaround mientras se arregla:
//         SUBSTR(DISPOSITIVO_LEGAL, 1, 4000) AS DISPOSITIVO_LEGAL
//      Lo mismo aplica a la columna "DU008-2025" (escapar con dobles comillas).
//
//   2) Default LIMIT del server es 1000, NO 10000 como dice la doc. Si tu
//      query devuelve >1000 filas, pasá `limit: 9500` explícito en el body
//      del POST junto al `sql` — sino trunca silenciosamente.
//         body = Json.FromValue([sql = sql, limit = 9500])
//
//   Las 4 queries de este template no son afectadas (Q1/Q2 usan endpoints GET,
//   Q3/Q4 hacen GROUP BY que devuelve <100 filas). Solo te impacta si las
//   modificás para traer registros transaccionales (SELECT *).
// ============================================================================


// === QUERY 1 ────────────────────────────────────────────────────────────────
// Nombre: 01_Serie_Anual
// Devuelve: 14 filas (2013-2026) con PIM, Devengado y Avance % nacional
// Usa el endpoint REST /serie sin SQL (más cacheable + sin rate limit)
// ----------------------------------------------------------------------------
let
    resp   = Web.Contents("https://app.gestionpublicaperu.com.pe/api/insights/serie"),
    json   = Json.Document(resp),
    tabla  = Table.FromRecords(json[serie]),
    tipada = Table.TransformColumnTypes(tabla, {
                {"anio",        Int64.Type},
                {"pim_mil_M",   type number},
                {"dev_mil_M",   type number},
                {"avance_pct",  type number},
                {"es_parcial",  type logical}
             })
in
    tipada


// === QUERY 2 ────────────────────────────────────────────────────────────────
// Nombre: 02_Top_Sectores_Ultimo_Anio
// Devuelve: top 20 sectores por PIM del año más reciente
// ----------------------------------------------------------------------------
let
    resp   = Web.Contents("https://app.gestionpublicaperu.com.pe/api/insights/top-sectores?limit=20"),
    json   = Json.Document(resp),
    tabla  = Table.FromRecords(json[top]),
    tipada = Table.TransformColumnTypes(tabla, {
                {"sector",        type text},
                {"sector_nombre", type text},
                {"sector_full",   type text},
                {"pim_mil_M",     type number},
                {"dev_mil_M",     type number},
                {"avance_pct",    type number}
             })
in
    tipada


// === QUERY 3 ────────────────────────────────────────────────────────────────
// Nombre: 03_Departamentos_2025
// Devuelve: PIM y avance por departamento (excluye nacional/no asignado)
// Usa /query con SQL libre
// ----------------------------------------------------------------------------
let
    url    = "https://app.gestionpublicaperu.com.pe/api/insights/query",
    sql    = "SELECT DEPARTAMENTO_META AS departamento,
                     ROUND(SUM(MTO_PIM)/1e9, 2)                    AS pim_mil_M,
                     ROUND(SUM(DEVENGADO_)/1e9, 2)                 AS dev_mil_M,
                     ROUND(SUM(DEVENGADO_)*100
                         / NULLIF(SUM(MTO_PIM),0), 1)              AS avance_pct
              FROM mef_historico
              WHERE anio = (SELECT MAX(anio) FROM mef_historico)
                AND DEPARTAMENTO_META NOT LIKE '00%'
              GROUP BY DEPARTAMENTO_META
              ORDER BY pim_mil_M DESC",
    body   = Json.FromValue([sql = sql]),
    resp   = Web.Contents(url, [
                Content = body,
                Headers = [#"Content-Type" = "application/json"],
                ManualStatusHandling = {400, 429, 504}
             ]),
    json   = Json.Document(resp),
    tabla  = Table.FromRecords(json[filas]),
    tipada = Table.TransformColumnTypes(tabla, {
                {"departamento", type text},
                {"pim_mil_M",    type number},
                {"dev_mil_M",    type number},
                {"avance_pct",   type number}
             })
in
    tipada


// === QUERY 4 ────────────────────────────────────────────────────────────────
// Nombre: 04_Categoria_Por_Anio
// Devuelve: split corriente / capital / deuda × año (para chart de áreas)
// ----------------------------------------------------------------------------
let
    url    = "https://app.gestionpublicaperu.com.pe/api/insights/query",
    sql    = "SELECT anio,
                     CATEGORIA_GASTO AS categoria,
                     ROUND(SUM(MTO_PIM)/1e9, 2)        AS pim_mil_M,
                     ROUND(SUM(DEVENGADO_)/1e9, 2)     AS dev_mil_M
              FROM mef_historico
              WHERE CATEGORIA_GASTO IS NOT NULL
              GROUP BY anio, CATEGORIA_GASTO
              ORDER BY anio, categoria",
    body   = Json.FromValue([sql = sql]),
    resp   = Web.Contents(url, [
                Content = body,
                Headers = [#"Content-Type" = "application/json"],
                ManualStatusHandling = {400, 429, 504}
             ]),
    json   = Json.Document(resp),
    tabla  = Table.FromRecords(json[filas]),
    tipada = Table.TransformColumnTypes(tabla, {
                {"anio",      Int64.Type},
                {"categoria", type text},
                {"pim_mil_M", type number},
                {"dev_mil_M", type number}
             })
in
    tipada


// ============================================================================
// Medidas DAX sugeridas (después de cargar las 4 queries)
// ----------------------------------------------------------------------------
//
// Crear tabla 01_Serie_Anual:
//
//   PIM Total = SUM('01_Serie_Anual'[pim_mil_M])
//   Dev Total = SUM('01_Serie_Anual'[dev_mil_M])
//   Avance % Ponderado = DIVIDE([Dev Total], [PIM Total]) * 100
//
//   Crecimiento PIM vs 2013 =
//       VAR pim_2013   = CALCULATE([PIM Total], '01_Serie_Anual'[anio] = 2013)
//       VAR pim_actual = [PIM Total]
//       RETURN DIVIDE(pim_actual - pim_2013, pim_2013) * 100
//
// Visuales recomendados:
//   - 4 KPI cards: PIM Total, Dev Total, Avance % Ponderado, Crecimiento PIM vs 2013
//   - Line chart: 01_Serie_Anual · eje X=anio · eje Y=pim_mil_M + dev_mil_M
//   - Bar chart horizontal: 02_Top_Sectores_Ultimo_Anio · eje=sector_nombre · valor=pim_mil_M
//   - Map (filled): 03_Departamentos_2025 · ubicación=departamento · tamaño=pim_mil_M
//   - Area stacked: 04_Categoria_Por_Anio · eje X=anio · leyenda=categoria · eje Y=pim_mil_M
//
// ============================================================================
