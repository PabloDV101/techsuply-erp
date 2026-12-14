import { useState } from 'react'
import { Alert, Button, MenuItem, Paper, Stack, Table, TableBody, TableCell, TableHead, TablePagination, TableRow, TextField, Typography } from '@mui/material'
import { useQuery } from '@tanstack/react-query'
import { http } from '../../api/http'
import { PATHS } from '../../config/contract'
import { normalizePage, type Row } from '../../shared/api'
import CampoFecha from '../../shared/CampoFecha'
import { fechaHora } from '../../shared/format'

type AuditRow = Row & { usuarioId?: number | null; actorTipo: string; modulo: string; entidad: string; entidadId?: number | null; accion: string; resultado: string; motivoCodigo?: string | null; fecha: string; camposModificados: string[]; estadoAnterior?: string | null; estadoNuevo?: string | null }
export default function AuditoriaPage() {
  const [page, setPage] = useState(0); const [filter, setFilter] = useState({ usuarioId: '', modulo: '', entidad: '', entidadId: '', desde: '', hasta: '', resultado: '' }); const [applied, setApplied] = useState(filter)
  const query = useQuery({ queryKey: [PATHS.auditEvents, page, applied], queryFn: async () => {
    const params: Record<string, string | number> = { page, size: 20, sort: 'fecha', direction: 'desc' }
    for (const [key, value] of Object.entries(applied)) if (value) params[key] = ['desde','hasta'].includes(key) ? new Date(value).toISOString() : value
    return normalizePage((await http.get(PATHS.auditEvents, { params })).data) as { rows: AuditRow[]; total: number }
  } })
  const apply = () => { setPage(0); setApplied(filter) }
  return <Stack spacing={2}><div><Typography variant="h4">Auditoría</Typography><Typography color="text.secondary">Consulta de solo lectura. Los filtros se combinan y las fechas se envían como instantes UTC.</Typography></div>
    <Paper sx={{ p: 2 }}><Stack direction={{ xs: 'column', md: 'row' }} spacing={1.5} useFlexGap sx={{ flexWrap: 'wrap' }}><TextField label="ID usuario" value={filter.usuarioId} onChange={(e) => setFilter({ ...filter, usuarioId: e.target.value })}/><TextField label="Módulo (código)" value={filter.modulo} onChange={(e) => setFilter({ ...filter, modulo: e.target.value.toUpperCase() })}/><TextField label="Entidad (código)" value={filter.entidad} onChange={(e) => setFilter({ ...filter, entidad: e.target.value.toUpperCase() })}/><TextField label="ID entidad" value={filter.entidadId} onChange={(e) => setFilter({ ...filter, entidadId: e.target.value })}/><CampoFecha label="Desde" conHora opcional value={filter.desde} onChange={(value) => setFilter({ ...filter, desde: value })}/><CampoFecha label="Hasta" conHora opcional value={filter.hasta} onChange={(value) => setFilter({ ...filter, hasta: value })}/><TextField select label="Resultado" sx={{ minWidth: 150 }} value={filter.resultado} onChange={(e) => setFilter({ ...filter, resultado: e.target.value })}><MenuItem value="">Todos</MenuItem><MenuItem value="EXITO">Éxito</MenuItem><MenuItem value="DENEGADO">Denegado</MenuItem></TextField><Button variant="contained" onClick={apply}>Buscar</Button><Button onClick={() => { const empty = { usuarioId: '', modulo: '', entidad: '', entidadId: '', desde: '', hasta: '', resultado: '' }; setFilter(empty); setPage(0); setApplied(empty) }}>Limpiar</Button></Stack></Paper>
    {query.isError && <Alert severity="error">No se pudo consultar auditoría. Verifica los filtros o vuelve a intentar.</Alert>}
    <Paper sx={{ overflowX: 'auto' }}><Table size="small"><TableHead><TableRow>{['Fecha','Actor','Usuario ID','Módulo','Entidad','ID entidad','Acción','Resultado','Motivo','Campos','Estado anterior','Estado nuevo'].map((x) => <TableCell key={x}>{x}</TableCell>)}</TableRow></TableHead><TableBody>{(query.data?.rows || []).map((e) => <TableRow key={e.id}><TableCell>{fechaHora(e.fecha, true)}</TableCell><TableCell>{e.actorTipo}</TableCell><TableCell>{e.usuarioId ?? '—'}</TableCell><TableCell>{e.modulo}</TableCell><TableCell>{e.entidad}</TableCell><TableCell>{e.entidadId ?? '—'}</TableCell><TableCell>{e.accion}</TableCell><TableCell>{e.resultado}</TableCell><TableCell>{e.motivoCodigo || '—'}</TableCell><TableCell>{e.camposModificados?.join(', ') || '—'}</TableCell><TableCell>{e.estadoAnterior || '—'}</TableCell><TableCell>{e.estadoNuevo || '—'}</TableCell></TableRow>)}{query.isLoading && <TableRow><TableCell colSpan={12}>Cargando eventos…</TableCell></TableRow>}{!query.isLoading && !query.isError && !query.data?.rows.length && <TableRow><TableCell colSpan={12}>No hay eventos para estos filtros.</TableCell></TableRow>}</TableBody></Table><TablePagination component="div" count={query.data?.total || 0} page={page} rowsPerPage={20} rowsPerPageOptions={[20]} onPageChange={(_, value) => setPage(value)} /></Paper>
  </Stack>
}
