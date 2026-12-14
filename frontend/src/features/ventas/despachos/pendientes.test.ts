import { describe, expect, it } from 'vitest'
import { pendientesPorDespachar } from './pendientes'

const borrador = (cantidad: number) => ({ id: 9, estado: 'BORRADOR', detalles: [{ detallePedidoId: 1, cantidad }] })

describe('pendientes por despachar', () => {
  it('permite despachar el resto después de confirmar un despacho parcial', () => {
    const detalles = [
      { id: 1, cantidad: 4, cantidadReservada: 2, cantidadDespachada: 2 },
      { id: 2, cantidad: 5, cantidadReservada: 0, cantidadDespachada: 5 },
    ]
    const confirmado = { id: 8, estado: 'CONFIRMADO', detalles: [{ detallePedidoId: 1, cantidad: 2 }] }
    expect([...pendientesPorDespachar(detalles, [confirmado])]).toEqual([['1', 2], ['2', 0]])
  })

  it('descuenta lo asignado a otros borradores', () => {
    const detalles = [{ id: 1, cantidad: 4, cantidadReservada: 4, cantidadDespachada: 0 }]
    expect(pendientesPorDespachar(detalles, []).get('1')).toBe(4)
    expect(pendientesPorDespachar(detalles, [borrador(3)]).get('1')).toBe(1)
  })
})
