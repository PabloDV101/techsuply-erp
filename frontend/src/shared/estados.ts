/**
 * Catálogo de estados documentales: etiqueta legible y color semántico por código del backend.
 * Funciones puras sin dependencias de React para poder reutilizarlas y probarlas aisladamente.
 */
export type EstadoColor = 'default' | 'info' | 'success' | 'warning' | 'error'
export interface EstadoInfo { label: string; color: EstadoColor }

const ESTADOS: Readonly<Record<string, EstadoInfo>> = Object.freeze({
  BORRADOR: { label: 'Borrador', color: 'default' },
  PENDIENTE_APROBACION: { label: 'Pendiente de aprobación', color: 'warning' },
  BAJA: { label: 'Baja rotación', color: 'warning' },
  APROBADA: { label: 'Aprobada', color: 'info' },
  PARCIAL: { label: 'Recibida parcial', color: 'warning' },
  COMPLETA: { label: 'Completa', color: 'success' },
  CANCELADA: { label: 'Cancelada', color: 'error' },
  CONFIRMADA: { label: 'Confirmada', color: 'success' },
  ANULADA: { label: 'Anulada', color: 'error' },
  EN_CONTEO: { label: 'En conteo', color: 'info' },
  PROGRAMADO: { label: 'Programado', color: 'info' },
  EN_CAPTURA: { label: 'En captura', color: 'info' },
  CERRADO: { label: 'Cerrado', color: 'success' },
  POSITIVO: { label: 'Ajuste positivo', color: 'success' },
  NEGATIVO: { label: 'Ajuste negativo', color: 'error' },
  APROBADO: { label: 'Aprobado', color: 'info' },
  RECHAZADO: { label: 'Rechazado', color: 'error' },
  APLICADO: { label: 'Aplicado', color: 'success' },
  CANCELADO: { label: 'Cancelado', color: 'error' },
  ENTRADA: { label: 'Entrada', color: 'success' },
  SALIDA: { label: 'Salida', color: 'warning' },
  TRASLADO: { label: 'Traslado', color: 'info' },
  AJUSTE_POSITIVO: { label: 'Ajuste (+)', color: 'success' },
  AJUSTE_NEGATIVO: { label: 'Ajuste (−)', color: 'error' },
  AGOTADO: { label: 'Agotado', color: 'error' },
  CRITICO: { label: 'Crítico', color: 'error' },
  BAJO: { label: 'Bajo mínimo', color: 'warning' },
  OK: { label: 'Normal', color: 'success' },
  ENVIADA: { label: 'Enviada', color: 'info' },
  VIGENTE: { label: 'Vigente', color: 'info' },
  PARCIALMENTE_DESPACHADO: { label: 'Parcialmente despachado', color: 'warning' },
  PARCIALMENTE_RECIBIDA: { label: 'Recibida parcialmente', color: 'warning' },
  RECIBIDA: { label: 'Recibida', color: 'success' },
  PENDIENTE: { label: 'Pendiente', color: 'warning' },
  ACEPTADA: { label: 'Aceptada', color: 'success' },
  RECHAZADA: { label: 'Rechazada', color: 'error' },
  CONVERTIDA: { label: 'Convertida a pedido', color: 'success' },
  CONFIRMADO: { label: 'Confirmado', color: 'info' },
  RETENIDO_CREDITO: { label: 'Retenido por crédito', color: 'warning' },
  DESPACHO_PARCIAL: { label: 'Despacho parcial', color: 'warning' },
  EMITIDA: { label: 'Emitida', color: 'info' },
  PAGO_PARCIAL: { label: 'Pago parcial', color: 'warning' },
  PAGADA: { label: 'Pagada', color: 'success' },
  AL_DIA: { label: 'Al día', color: 'success' },
  EN_RIESGO: { label: 'En riesgo', color: 'warning' },
  EXCEDIDO: { label: 'Límite excedido', color: 'error' },
  BLOQUEADO: { label: 'Bloqueado', color: 'error' },
  ALTA: { label: 'Alta rotación', color: 'success' },
  MEDIA: { label: 'Media', color: 'info' },
  SIN_MOVIMIENTO: { label: 'Sin movimiento', color: 'default' },
  DISPONIBLE: { label: 'Disponible', color: 'success' },
  NO_DISPONIBLE: { label: 'No disponible', color: 'warning' },
  // Estados presentes en el backend que antes se mostraban como código crudo.
  VENCIDA: { label: 'Vencida', color: 'default' },
  DESPACHADO: { label: 'Despachado', color: 'success' },
  ABIERTO: { label: 'Abierto', color: 'info' },
  CONTABILIZADO: { label: 'Contabilizado', color: 'success' },
  CONTABILIZADA: { label: 'Contabilizada', color: 'success' },
  REVERSADO: { label: 'Reversado', color: 'warning' },
  REGISTRADO: { label: 'Registrado', color: 'info' },
  REGISTRADA: { label: 'Registrada', color: 'info' },
  VALIDADA: { label: 'Validada', color: 'info' },
  LEIDA: { label: 'Leída', color: 'default' },
  NO_LEIDA: { label: 'No leída', color: 'info' },
})

/** Información de presentación de un estado; los códigos desconocidos se muestran tal cual. */
export const estadoInfo = (estado: unknown): EstadoInfo =>
  ESTADOS[String(estado)] ?? { label: estado == null || estado === '' ? '—' : String(estado), color: 'default' }

export const estadoLabel = (estado: string): string => estadoInfo(estado).label

export const ESTADOS_OC = ['BORRADOR', 'PENDIENTE_APROBACION', 'APROBADA', 'ENVIADA', 'PARCIALMENTE_RECIBIDA', 'RECIBIDA', 'CANCELADA']
export const ESTADOS_RECEPCION = ['PENDIENTE', 'CONFIRMADA', 'CANCELADA']
export const ESTADOS_CONTEO = ['PROGRAMADO', 'EN_CAPTURA', 'CERRADO', 'CANCELADO']
export const TIPOS_MOVIMIENTO = ['ENTRADA', 'SALIDA']
export const NIVELES_ALERTA = ['AGOTADO', 'CRITICO', 'BAJO']
export const ESTADOS_COTIZACION = ['BORRADOR', 'VIGENTE', 'ACEPTADA', 'VENCIDA', 'CANCELADA']
export const ESTADOS_PEDIDO = ['BORRADOR', 'CONFIRMADO', 'PARCIALMENTE_DESPACHADO', 'DESPACHADO', 'CANCELADO']
export const ESTADOS_DESPACHO = ['BORRADOR', 'CONFIRMADO', 'CANCELADO']
export const ESTADOS_FACTURA = ['EMITIDA']
export const ESTADOS_CREDITO = ['AL_DIA', 'EN_RIESGO', 'EXCEDIDO', 'BLOQUEADO']
