import { AxiosError, AxiosHeaders } from 'axios'
import { describe, expect, it } from 'vitest'
import { errorMessage } from './http'

const apiError = (status: number, data: unknown) => {
  const config = { headers: new AxiosHeaders() }
  return new AxiosError('fail', 'ERR', config, {}, { status, statusText: '', headers: {}, config, data })
}

describe('errorMessage', () => {
  it('muestra el mensaje de negocio del contrato ApiError', () => {
    expect(errorMessage(apiError(409, { status: 409, code: 'CONFLICT', message: 'La cotización debe estar aceptada y vigente' })))
      .toBe('La cotización debe estar aceptada y vigente')
  })

  it('usa textos genéricos para 5xx y para errores sin cuerpo', () => {
    expect(errorMessage(apiError(500, { message: 'detalle interno' }))).toMatch(/servidor no está disponible/)
    expect(errorMessage(apiError(403, {}))).toBe('No tienes permiso para esta acción.')
    expect(errorMessage(apiError(404, undefined))).toBe('No se encontró el registro.')
  })

  it('distingue la falta de conexión y errores no HTTP', () => {
    expect(errorMessage(new AxiosError('Network Error'))).toMatch(/No hay conexión/)
    expect(errorMessage(new Error('falló la validación local'))).toBe('falló la validación local')
    expect(errorMessage('x')).toBe('Ocurrió un error inesperado.')
  })
})
