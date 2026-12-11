/**
 * Cricket statistical calculations, overs math, NRR, and safe CSV export helpers.
 */

export function oversDecimalToBalls(oversDecimal) {
  const num = Number(oversDecimal) || 0;
  const wholeOvers = Math.floor(num);
  const ballsPart = Math.round((num - wholeOvers) * 10);
  if (ballsPart < 0 || ballsPart > 5) {
    return wholeOvers * 6 + Math.min(5, Math.max(0, ballsPart));
  }
  return wholeOvers * 6 + ballsPart;
}

export function ballsToOversString(balls) {
  const safe = Math.max(0, Math.floor(Number(balls) || 0));
  const overs = Math.floor(safe / 6);
  const rem = safe % 6;
  return `${overs}.${rem}`;
}

export function calcStrikeRate(runs, balls) {
  if (!balls || balls <= 0) return '0.00';
  return ((Number(runs) * 100) / Number(balls)).toFixed(2);
}

export function calcEconomy(runsConceded, ballsBowled) {
  if (!ballsBowled || ballsBowled <= 0) return '0.00';
  return ((Number(runsConceded) * 6) / Number(ballsBowled)).toFixed(2);
}

/**
 * Calculate Net Run Rate from verified team innings aggregates.
 * NRR = (RunsFor / OversFaced) - (RunsAgainst / OversBowled)
 */
export function calcNetRunRate({ runsFor, ballsFaced, runsAgainst, ballsBowled }) {
  if (!ballsFaced || !ballsBowled || ballsFaced <= 0 || ballsBowled <= 0) {
    return 0;
  }
  const forRate = (runsFor * 6) / ballsFaced;
  const againstRate = (runsAgainst * 6) / ballsBowled;
  return Number((forRate - againstRate).toFixed(3));
}

export function formatNRR(nrr) {
  const val = Number(nrr) || 0;
  const fixed = val.toFixed(3);
  return val > 0 ? `+${fixed}` : fixed;
}

/**
 * Neutralize spreadsheet formula injection and properly quote CSV fields.
 */
export function escapeCsvCell(value) {
  const raw = value === null || value === undefined ? '' : String(value);
  const safe = /^[=+\-@\t\r]/.test(raw) ? `'${raw}` : raw;
  return `"${safe.replace(/"/g, '""')}"`;
}

export function buildCsvContent(headers, rows) {
  const headLine = headers.map(escapeCsvCell).join(',');
  const bodyLines = rows.map((row) => row.map(escapeCsvCell).join(','));
  return [headLine, ...bodyLines].join('\r\n');
}
