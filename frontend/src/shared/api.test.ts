import { describe, expect, it } from 'vitest'
import { idValue, normalizePage } from './api'

describe('normalizePage', () => {
  it('acepta la PageResponse del backend', () => {
    expect(normalizePage({ content: [{ id: 1 }], totalElements: 41, page: 0, size: 20, totalPages: 3 }))
      .toEqual({ rows: [{ id: 1 }], total: 41 })
  })

  it('acepta arreglos de reportes agregados', () => {
    expect(normalizePage([{ id: 'a' }, { id: 'b' }])).toEqual({ rows: [{ id: 'a' }, { id: 'b' }], total: 2 })
  })

  it('rechaza respuestas con formato inesperado', () => {
    expect(() => normalizePage(null)).toThrow(/formato de página/)
    expect(() => normalizePage({ items: [] })).toThrow(/formato de página/)
    expect(() => normalizePage({ content: [], totalElements: -1 })).toThrow(/totalElements/)
  })
})

describe('idValue', () => {
  it('convierte ids numéricos y conserva UUID', () => {
    expect(idValue('42')).toBe(42)
    expect(idValue('5f0c-uuid')).toBe('5f0c-uuid')
  })
})
