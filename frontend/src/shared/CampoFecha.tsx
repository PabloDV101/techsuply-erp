import { useState } from 'react'
import type { SxProps, Theme } from '@mui/material'
import { DatePicker } from '@mui/x-date-pickers/DatePicker'
import { DateTimePicker } from '@mui/x-date-pickers/DateTimePicker'
import { aFecha, aTextoIso } from './fechas'

interface Props {
  label: string
  /** Valor ISO que usa la API: AAAA-MM-DD, o AAAA-MM-DDTHH:mm con `conHora`. Vacío si no hay fecha. */
  value: string
  /** Recibe el valor ISO, o vacío mientras la fecha está incompleta o no es válida. */
  onChange: (value: string) => void
  onBlur?: () => void
  conHora?: boolean
  /** Muestra el botón para vaciar; solo para fechas opcionales. */
  opcional?: boolean
  size?: 'small' | 'medium'
  required?: boolean
  error?: boolean
  helperText?: string
  sx?: SxProps<Theme>
}

/** Campo de fecha único de la interfaz: siempre dd/mm/aaaa, sin depender del idioma del navegador. */
export default function CampoFecha({ label, value, onChange, onBlur, conHora = false, opcional = false, size, required, error, helperText, sx }: Props) {
  // Conserva lo tecleado mientras la fecha está incompleta; el padre solo ve valores ISO válidos o ''.
  const [interno, setInterno] = useState(() => aFecha(value))
  const mostrado = aTextoIso(interno, conHora) === value ? interno : aFecha(value)
  const comunes = {
    label, value: mostrado, sx,
    onChange: (fecha: typeof interno) => { setInterno(fecha); onChange(aTextoIso(fecha, conHora)) },
    slotProps: {
      textField: { size, required, helperText, onBlur, ...(error ? { error: true } : {}), slotProps: { inputLabel: { shrink: true } } },
      field: { clearable: opcional },
    },
  }
  return conHora
    ? <DateTimePicker {...comunes} format="DD/MM/YYYY HH:mm" ampm={false} />
    : <DatePicker {...comunes} format="DD/MM/YYYY" />
}
