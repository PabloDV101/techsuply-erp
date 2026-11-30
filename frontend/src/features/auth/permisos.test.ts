import { describe, expect, it } from 'vitest'
import { mapUser } from '../../config/contract'
import { tienePermisos } from './permisos'

describe('tienePermisos', () => {
  const otorgados = ['VENTAS_PEDIDOS_LEER', 'VENTAS_PEDIDOS_REGISTRAR']

  it('por defecto basta con uno de los permisos requeridos', () => {
    expect(tienePermisos(otorgados, ['COMPRAS_ORDENES_LEER', 'VENTAS_PEDIDOS_LEER'])).toBe(true)
    expect(tienePermisos(otorgados, ['COMPRAS_ORDENES_LEER'])).toBe(false)
  })

  it('con requireAll exige todos', () => {
    expect(tienePermisos(otorgados, otorgados, true)).toBe(true)
    expect(tienePermisos(otorgados, [...otorgados, 'VENTAS_PEDIDOS_CONFIRMAR'], true)).toBe(false)
  })

  it('sin sesión no concede nada', () => {
    expect(tienePermisos(undefined, ['X'])).toBe(false)
  })
})

describe('mapUser', () => {
  it('normaliza la respuesta de /auth/me y quita el prefijo ROLE_', () => {
    expect(mapUser({ id: 7, username: 'ana', correo: 'ana@example.test', roles: ['ROLE_VENTAS'], permisos: [{ codigo: 'VENTAS_PEDIDOS_LEER' }] }))
      .toEqual({ id: 7, identificador: 'ana', nombre: 'ana', roles: ['VENTAS'], permisos: ['VENTAS_PEDIDOS_LEER'] })
  })
})
