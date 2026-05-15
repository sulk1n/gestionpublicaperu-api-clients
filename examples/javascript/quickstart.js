/**
 * quickstart.js — Consulta básica al API de Gestión Pública Perú desde Node o browser.
 *
 * Ejecutar:
 *   node quickstart.js
 *
 * Requisitos: Node 18+ (con fetch nativo) o cualquier browser moderno.
 */

const API_URL = 'https://app.gestionpublicaperu.com.pe/api/insights/query';

async function consultar(sql, limit = 9500) {
  const resp = await fetch(API_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ sql, limit }),
  });

  if (!resp.ok) {
    if (resp.status === 429) throw new Error('Rate limit: 30 queries/min/IP. Esperá 60s.');
    if (resp.status === 400) {
      const err = await resp.json();
      throw new Error(`SQL inválido: ${err.detail}`);
    }
    throw new Error(`HTTP ${resp.status}`);
  }

  const data = await resp.json();
  if (!data.filas) throw new Error(`API devolvió error: ${JSON.stringify(data)}`);
  return data;
}

async function main() {
  const sql = `
    SELECT anio,
           ROUND(SUM(MTO_PIM) / 1e9, 1)    AS pim_mil_M,
           ROUND(SUM(DEVENGADO_) / 1e9, 1) AS dev_mil_M,
           ROUND(SUM(DEVENGADO_) * 100
               / NULLIF(SUM(MTO_PIM), 0), 1) AS avance_pct
    FROM mef_historico
    GROUP BY anio
    ORDER BY anio
  `;

  console.log('Consultando serie anual nacional 2013-presente...\n');
  const { columnas, filas, n_filas, ms } = await consultar(sql);

  console.log(`Devueltas ${n_filas} filas en ${ms} ms.\n`);
  console.table(filas);

  // Stat rápido: crecimiento del PIM 2013 vs último año
  const pim_2013 = filas.find(f => f.anio === 2013)?.pim_mil_M;
  const ultimo = filas[filas.length - 1];
  const pct = ((ultimo.pim_mil_M - pim_2013) / pim_2013 * 100).toFixed(1);
  console.log(`\nCrecimiento PIM ${ultimo.anio} vs 2013: +${pct}%`);
}

main().catch(err => {
  console.error('Error:', err.message);
  process.exit(1);
});
