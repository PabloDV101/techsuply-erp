import { useState } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { Alert, Button, Dialog, DialogActions, DialogContent, DialogTitle, Stack, TextField, Typography } from '@mui/material'
import { http, errorMessage } from '../../../api/http'
import { PATHS } from '../../../config/contract'
import { useLookup } from '../../../shared/api'
import { num } from '../../../shared/format'
import { useNotify } from '../../../shared/Notify'
import { AlmacenSelect, ProductoSelect } from '../../../shared/selects'

type Minimo = { producto_id: number; almacen_id: number; minimo: number | string }

/** Configura el mínimo explícito de un producto en un almacén (PUT /reports/inventory/minimums). */
export default function StockMinimoDialog({ onClose }: { onClose: () => void }) {
  const qc = useQueryClient()
  const notify = useNotify()
  const [productId, setProductId] = useState('')
  const [warehouseId, setWarehouseId] = useState('')
  const [minimum, setMinimum] = useState('')
  const warehouses = useLookup(PATHS.almacenes)
  const warehouseName = new Map((warehouses.data ?? []).map((w) => [String(w.id), String(w.nombre ?? w.codigo)]))

  const current = useQuery({
    queryKey: [PATHS.minimosAlmacen, productId],
    enabled: !!productId,
    queryFn: async () => (await http.get<Minimo[]>(PATHS.minimosAlmacen, { params: { productId } })).data,
  })

  const minimumValid = minimum !== '' && Number(minimum) >= 0 && /^\d{1,11}(\.\d{1,3})?$/.test(minimum)
  const save = useMutation({
    mutationFn: () => http.put(PATHS.minimosAlmacen, { productId: Number(productId), warehouseId: Number(warehouseId), minimum }),
    onSuccess: () => {
      for (const k of [[PATHS.minimosAlmacen], [PATHS.alertas], [PATHS.alertasResumen], [PATHS.minimosBajos]]) qc.invalidateQueries({ queryKey: k })
      notify('Mínimo por almacén guardado.')
      onClose()
    },
    onError: (e) => notify(errorMessage(e), 'error'),
  })

  return (
    <Dialog open onClose={onClose} fullWidth maxWidth="sm">
      <DialogTitle>Configurar mínimo por almacén</DialogTitle>
      <DialogContent>
        <Stack spacing={2} sx={{ mt: 1 }}>
          <ProductoSelect value={productId} onChange={setProductId} width="100%" />
          {productId && current.data && (
            <Typography variant="body2" color="text.secondary">
              {current.data.length === 0
                ? 'Este producto aún no tiene mínimos por almacén.'
                : `Mínimos actuales: ${current.data.map((m) => `${warehouseName.get(String(m.almacen_id)) ?? m.almacen_id}: ${num(m.minimo)}`).join(' · ')}`}
            </Typography>
          )}
          {current.error && <Alert severity="warning">{errorMessage(current.error)}</Alert>}
          <AlmacenSelect value={warehouseId} onChange={setWarehouseId} width="100%" />
          <TextField label="Mínimo" type="number" size="small" value={minimum} onChange={(e) => setMinimum(e.target.value)}
            slotProps={{ htmlInput: { min: 0, step: 'any' } }} error={minimum !== '' && !minimumValid}
            helperText={minimum !== '' && !minimumValid ? 'Indica un número ≥ 0 con hasta 3 decimales.' : 'El reporte de stock bajo compara el disponible del almacén contra este valor.'} />
        </Stack>
      </DialogContent>
      <DialogActions sx={{ px: 3, pb: 2 }}>
        <Button onClick={onClose}>Cancelar</Button>
        <Button variant="contained" disabled={!productId || !warehouseId || !minimumValid || save.isPending} onClick={() => save.mutate()}>
          {save.isPending ? 'Guardando…' : 'Guardar'}
        </Button>
      </DialogActions>
    </Dialog>
  )
}
