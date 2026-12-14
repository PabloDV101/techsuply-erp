import { describe, expect, it } from 'vitest'
import dayjs from 'dayjs'
import { aFecha, aTextoIso } from './fechas'
import { fecha, fechaHora, rangoFechas } from './format'

describe('fechas en dd/mm/aaaa', () => {
  it('muestra día y mes con dos dígitos y año completo', () => {
    expect(fecha('2026-12-09')).toBe('09/12/2026')
    expect(rangoFechas('2026-11-01', '2026-11-30')).toBe('01/11/2026 — 30/11/2026')
    expect(fecha(null)).toBe('—')
    expect(fechaHora(undefined)).toBe('—')
  })

  it('agrega la hora local en formato de 24 horas', () => {
    const instante = new Date(2026, 11, 9, 14, 5, 7).toISOString()
    expect(fechaHora(instante)).toBe('09/12/2026 14:05')
    expect(fechaHora(instante, true)).toBe('09/12/2026 14:05:07')
  })

  it('convierte el valor del campo a ISO y vuelve sin cambiar de día', () => {
    expect(aTextoIso(aFecha('2026-02-03'))).toBe('2026-02-03')
    expect(aTextoIso(aFecha('2026-02-03T08:30'), true)).toBe('2026-02-03T08:30')
  })

  it('no entrega fechas incompletas o inválidas', () => {
    expect(aFecha('')).toBeNull()
    expect(aTextoIso(null)).toBe('')
    expect(aTextoIso(dayjs('no-es-fecha'))).toBe('')
    expect(aTextoIso(dayjs('0202-01-01'))).toBe('')
  })
})
