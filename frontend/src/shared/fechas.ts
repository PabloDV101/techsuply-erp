import dayjs, { type Dayjs } from 'dayjs'

export const aFecha = (iso: string): Dayjs | null => (iso ? dayjs(iso) : null)

/** Texto ISO para la API; vacío si la fecha falta, es inválida o el año aún se está escribiendo. */
export const aTextoIso = (fecha: Dayjs | null, conHora = false) =>
  fecha?.isValid() && fecha.year() >= 1900 ? fecha.format(conHora ? 'YYYY-MM-DDTHH:mm' : 'YYYY-MM-DD') : ''
