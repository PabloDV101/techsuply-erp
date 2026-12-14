import type { Row } from '../../../shared/api'

/**
 * Cantidad que aún puede despacharse por línea de pedido (clave: id del detalle).
 * Misma regla que DespachoService.validarLineas: al confirmar un despacho el servidor ya
 * descuenta la reserva, así que el límite es el menor entre lo reservado y lo no despachado,
 * menos lo asignado a otros borradores.
 */
export function pendientesPorDespachar(detalles: Row[], despachos: Row[]): Map<string, number> {
  const asignado = new Map<string, number>()
  for (const despacho of despachos) {
    if (despacho.estado !== 'BORRADOR') continue
    for (const linea of despacho.detalles ?? []) {
      const id = String(linea.detallePedidoId)
      asignado.set(id, (asignado.get(id) ?? 0) + Number(linea.cantidad))
    }
  }
  return new Map(detalles.map((detalle) => {
    const id = String(detalle.id)
    const porEntregar = Number(detalle.cantidad) - Number(detalle.cantidadDespachada ?? 0)
    return [id, Math.min(Number(detalle.cantidadReservada), porEntregar) - (asignado.get(id) ?? 0)]
  }))
}
