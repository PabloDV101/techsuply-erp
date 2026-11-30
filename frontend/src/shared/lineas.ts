/** Modelo y cálculos puros de las líneas de documentos comerciales (cotizaciones y pedidos). */
export interface LineaValues { productoId: string; cantidad: string; precioUnitario: string; descuentoPct: string; tasaImpuesto: string }
export interface DocValues { clienteId: string; vigenciaHasta: string; detalles: LineaValues[] }

const num = (value: string) => Number(value) || 0

/** Importe antes de impuestos: cantidad × precio × (1 − descuento%). Valores vacíos o inválidos cuentan como 0. */
export const lineTotal = (line: LineaValues): number =>
  num(line.cantidad) * num(line.precioUnitario) * (1 - num(line.descuentoPct) / 100)

/** Subtotal estimado del documento (el backend recalcula y redondea por línea con HALF_UP). */
export const subtotal = (lines: readonly LineaValues[]): number => lines.reduce((sum, line) => sum + lineTotal(line), 0)

export const emptyLine = (): LineaValues => ({ productoId: '', cantidad: '1', precioUnitario: '', descuentoPct: '0', tasaImpuesto: '0' })
