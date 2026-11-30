import { Chip } from '@mui/material'
import { estadoInfo } from './estados'

export function EstadoChip({ estado }: { estado: unknown }) {
  const e = estadoInfo(estado)
  return <Chip size="small" label={e.label} color={e.color} variant="outlined" />
}
