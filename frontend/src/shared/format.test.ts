import { describe, expect, it } from 'vitest'
import { exactDecimal } from '../features/reporteria/reportingApi'
import { money, num, productoLabel, txt } from './format'

describe('formato numérico es-MX', () => {
  it('money usa coma de miles y punto decimal', () => {
    expect(money(23000)).toBe('23,000.00')
    expect(money('1234.5')).toBe('1,234.50')
    expect(money(null)).toBe('—')
  })

  it('exactDecimal no mezcla separadores y no pierde precisión', () => {
    expect(exactDecimal('23000.00', 2)).toBe('23,000.00')
    expect(exactDecimal('-1234567.891', 2)).toBe('-1,234,567.89')
    expect(exactDecimal('12345678901234567890.5')).toBe('12,345,678,901,234,567,890.5')
    expect(exactDecimal('7', 2)).toBe('7.00')
    expect(exactDecimal('N/D')).toBe('N/D')
    expect(exactDecimal(null)).toBe('—')
  })

  it('num y money producen el mismo estilo que exactDecimal', () => {
    expect(num(1234.5)).toBe('1,234.5')
    expect(money(23000)).toBe(exactDecimal('23000', 2))
  })
})

describe('textos de presentación', () => {
  it('txt elige el nombre más legible de un objeto anidado', () => {
    expect(txt({ nombreRazonSocial: 'ACME', codigo: 'C1' })).toBe('ACME')
    expect(txt('')).toBe('—')
  })

  it('productoLabel combina SKU y nombre', () => {
    expect(productoLabel({ sku: 'SKU-1', nombre: 'Cable' })).toBe('SKU-1 — Cable')
    expect(productoLabel(null)).toBe('—')
  })
})
