/** Convención numérica única de la interfaz: es-MX (1,234.56), coherente con `exactDecimal`. */
const LOCALE_NUMEROS = 'es-MX'

export const money = (n: unknown) =>
  n == null || n === '' ? '—' : Number(n).toLocaleString(LOCALE_NUMEROS, { minimumFractionDigits: 2, maximumFractionDigits: 2 })

export const num = (n: unknown) => (n == null || n === '' ? '—' : Number(n).toLocaleString(LOCALE_NUMEROS, { maximumFractionDigits: 3 }))

/** Convención única de fechas: dd/mm/aaaa, independiente del idioma del navegador. */
const LOCALE_FECHAS = 'es-MX'
const DIA: Intl.DateTimeFormatOptions = { day: '2-digit', month: '2-digit', year: 'numeric' }

export const fecha = (s: unknown) => {
  if (!s) return '—'
  const str = String(s)
  return new Date(str.length === 10 ? `${str}T00:00:00` : str).toLocaleDateString(LOCALE_FECHAS, DIA)
}

/** Muestra un texto o, si llega un objeto anidado, su nombre más legible. */
export const txt = (v: unknown): string => {
  if (v == null || v === '') return '—'
  if (typeof v === 'object') {
    const o = v as Record<string, unknown>
    return String(o.nombreRazonSocial ?? o.razonSocial ?? o.nombre ?? o.descripcion ?? o.codigo ?? '—')
  }
  return String(v)
}

const businessDateInput = (date: Date, daysOffset = 0) => {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'America/Mexico_City', year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(date)
  const part = (type: Intl.DateTimeFormatPartTypes) => Number(parts.find((item) => item.type === type)?.value)
  return new Date(Date.UTC(part('year'), part('month') - 1, part('day') - daysOffset)).toISOString().slice(0, 10)
}

export const today = () => businessDateInput(new Date())

export const fechaHora = (s: unknown, conSegundos = false) => {
  if (!s) return '—'
  const instante = new Date(String(s))
  const hora = instante.toLocaleTimeString(LOCALE_FECHAS, {
    hour: '2-digit', minute: '2-digit', hourCycle: 'h23', ...(conSegundos ? { second: '2-digit' } : {}),
  })
  return `${fecha(instante.toISOString())} ${hora}`
}

/** Intervalo legible, p. ej. el de un periodo contable. */
export const rangoFechas = (inicio: unknown, fin: unknown) => `${fecha(inicio)} — ${fecha(fin)}`

export const daysAgo = (days: number) => {
  return businessDateInput(new Date(), days)
}

export const productoLabel = (p: any) => (p ? `${p.sku ?? p.codigo ?? ''} — ${p.nombre ?? p.descripcion ?? ''}` : '—')
