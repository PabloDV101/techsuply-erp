import { describe, expect, it } from 'vitest'
import { emptyLine, lineTotal, subtotal } from './lineas'

const linea = (cantidad: string, precioUnitario: string, descuentoPct = '0') =>
  ({ ...emptyLine(), productoId: '1', cantidad, precioUnitario, descuentoPct })

describe('cálculo de líneas comerciales', () => {
  it('aplica cantidad, precio y descuento porcentual', () => {
    expect(lineTotal(linea('3', '10', '10'))).toBeCloseTo(27)
  })

  it('trata valores vacíos o inválidos como cero', () => {
    expect(lineTotal(linea('', '10'))).toBe(0)
    expect(lineTotal(linea('2', 'abc'))).toBe(0)
  })

  it('suma el subtotal del documento sin mutar las líneas', () => {
    const lines = Object.freeze([linea('2', '5'), linea('1', '100', '50')])
    expect(subtotal(lines)).toBeCloseTo(60)
    expect(subtotal([])).toBe(0)
  })

  it('crea una línea vacía nueva en cada llamada', () => {
    expect(emptyLine()).not.toBe(emptyLine())
    expect(emptyLine()).toMatchObject({ cantidad: '1', descuentoPct: '0', tasaImpuesto: '0' })
  })
})
