import { describe, expect, it } from 'vitest'
import { ESTADOS_COTIZACION, ESTADOS_OC, ESTADOS_PEDIDO, estadoInfo, estadoLabel } from './estados'

describe('catálogo de estados', () => {
  it('traduce códigos del backend a etiquetas y colores', () => {
    expect(estadoInfo('PENDIENTE_APROBACION')).toEqual({ label: 'Pendiente de aprobación', color: 'warning' })
    expect(estadoLabel('PARCIALMENTE_DESPACHADO')).toBe('Parcialmente despachado')
  })

  it('tiene etiqueta para todos los estados de los filtros', () => {
    for (const estado of [...ESTADOS_OC, ...ESTADOS_COTIZACION, ...ESTADOS_PEDIDO]) {
      expect(estadoLabel(estado), estado).not.toBe(estado)
    }
  })

  it('muestra códigos desconocidos tal cual y vacíos como guion', () => {
    expect(estadoInfo('NUEVO_ESTADO')).toEqual({ label: 'NUEVO_ESTADO', color: 'default' })
    expect(estadoInfo(null).label).toBe('—')
    expect(estadoInfo('').label).toBe('—')
  })
})
