import { lazy } from 'react'
import { Navigate, Route, Routes } from 'react-router-dom'
import LoginPage from './features/auth/LoginPage'
import ProtectedRoute from './features/auth/ProtectedRoute'
import AppLayout from './layout/AppLayout'
import PermissionGate from './features/auth/PermissionGate'
import { PERM } from './config/contract'

// Code-splitting por ruta: cada módulo se descarga al visitarlo por primera vez (el layout muestra
// un indicador mientras tanto). Reduce el JavaScript inicial necesario para iniciar sesión.
const DashboardPage = lazy(() => import('./features/dashboard/DashboardPage'))
const CategoriasPage = lazy(() => import('./features/categorias/CategoriasPage'))
const DepartamentosPage = lazy(() => import('./features/departamentos/DepartamentosPage'))
const AlmacenesPage = lazy(() => import('./features/almacenes/AlmacenesPage'))
const ProveedoresPage = lazy(() => import('./features/proveedores/ProveedoresPage'))
const ProductosPage = lazy(() => import('./features/productos/ProductosPage'))
const OrdenesPage = lazy(() => import('./features/compras/ordenes/OrdenesPage'))
const RecepcionesPage = lazy(() => import('./features/compras/recepciones/RecepcionesPage'))
const ExistenciasPage = lazy(() => import('./features/inventario/existencias/ExistenciasPage'))
const MovimientosPage = lazy(() => import('./features/inventario/movimientos/MovimientosPage'))
const AjustesPage = lazy(() => import('./features/inventario/ajustes/AjustesPage'))
const ConteosPage = lazy(() => import('./features/inventario/conteos/ConteosPage'))
const AlertasPage = lazy(() => import('./features/inventario/alertas/AlertasPage'))
const RotacionPage = lazy(() => import('./features/inventario/reportes/RotacionPage'))
const ClientesPage = lazy(() => import('./features/clientes/ClientesPage'))
const CotizacionesPage = lazy(() => import('./features/ventas/documentos/CotizacionesPage'))
const PedidosPage = lazy(() => import('./features/ventas/documentos/PedidosPage'))
const DespachosPage = lazy(() => import('./features/ventas/despachos/DespachosPage'))
const FacturasPage = lazy(() => import('./features/ventas/facturas/FacturasPage'))
const ContabilidadPage = lazy(() => import('./features/contabilidad/ContabilidadPage'))
const ReportesPage = lazy(() => import('./features/reporteria/ReportesPage'))
const SeguridadPage = lazy(() => import('./features/seguridad/SeguridadPage'))
const AuditoriaPage = lazy(() => import('./features/seguridad/AuditoriaPage'))
const NotificacionesPage = lazy(() => import('./features/notificaciones/NotificacionesPage'))

export default function App() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/registro" element={<Navigate to="/login" replace />} />
      <Route path="/recuperar-cuenta" element={<Navigate to="/login" replace />} />
      <Route element={<ProtectedRoute />}>
        <Route element={<AppLayout />}>
          <Route index element={<DashboardPage />} />
          <Route path="seguridad" element={<PermissionGate permissions={[PERM.seguridadUsuariosAdmin, PERM.seguridadRolesAdmin, PERM.seguridadPermisosAdmin]}><SeguridadPage /></PermissionGate>} />
          <Route path="auditoria" element={<PermissionGate permissions={[PERM.seguridadAuditoriaLeer]}><AuditoriaPage /></PermissionGate>} />
          <Route path="notificaciones" element={<NotificacionesPage />} />
          <Route path="reportes" element={<PermissionGate permissions={[PERM.facturaProveedorLeer, PERM.facturasLeer, PERM.alertasLeer, PERM.reportesInventarioLeer, PERM.reportesContablesLeer]}><ReportesPage /></PermissionGate>} />
          <Route path="categorias" element={<PermissionGate permissions={[PERM.categoriasLeer]}><CategoriasPage /></PermissionGate>} />
          <Route path="departamentos" element={<PermissionGate permissions={[PERM.departamentosLeer]}><DepartamentosPage /></PermissionGate>} />
          <Route path="almacenes" element={<PermissionGate permissions={[PERM.almacenesLeer]}><AlmacenesPage /></PermissionGate>} />
          <Route path="proveedores" element={<PermissionGate permissions={[PERM.proveedoresLeer]}><ProveedoresPage /></PermissionGate>} />
          <Route path="productos" element={<PermissionGate permissions={[PERM.productosLeer]}><ProductosPage /></PermissionGate>} />
          <Route path="ordenes-compra" element={<PermissionGate permissions={[PERM.ordenesLeer]}><OrdenesPage /></PermissionGate>} />
          <Route path="recepciones" element={<PermissionGate permissions={[PERM.recepcionesLeer]}><RecepcionesPage /></PermissionGate>} />
          <Route path="inventario">
            <Route index element={<Navigate to="existencias" replace />} />
            <Route path="existencias" element={<PermissionGate permissions={[PERM.existenciasLeer]}><ExistenciasPage /></PermissionGate>} />
            <Route path="movimientos" element={<PermissionGate permissions={[PERM.movimientosLeer]}><MovimientosPage /></PermissionGate>} />
            <Route path="ajustes" element={<PermissionGate permissions={[PERM.ajustesLeer]}><AjustesPage /></PermissionGate>} />
            <Route path="conteos" element={<PermissionGate permissions={[PERM.conteosLeer]}><ConteosPage /></PermissionGate>} />
            <Route path="alertas" element={<PermissionGate permissions={[PERM.alertasLeer]}><AlertasPage /></PermissionGate>} />
            <Route path="rotacion" element={<PermissionGate permissions={[PERM.reportesInventarioLeer]}><RotacionPage /></PermissionGate>} />
          </Route>
          <Route path="ventas">
            <Route index element={<Navigate to="clientes" replace />} />
            <Route path="clientes" element={<PermissionGate permissions={[PERM.clientesLeer]}><ClientesPage /></PermissionGate>} />
            <Route path="cotizaciones" element={<PermissionGate permissions={[PERM.cotizacionesLeer]}><CotizacionesPage /></PermissionGate>} />
            <Route path="pedidos" element={<PermissionGate permissions={[PERM.pedidosLeer]}><PedidosPage /></PermissionGate>} />
            <Route path="despachos" element={<PermissionGate permissions={[PERM.despachoLeer]}><DespachosPage /></PermissionGate>} />
            <Route path="facturas" element={<PermissionGate permissions={[PERM.facturasLeer]}><FacturasPage /></PermissionGate>} />
          </Route>
          <Route path="contabilidad" element={<PermissionGate permissions={Object.values(PERM).filter((permission) => permission.startsWith('CONTABILIDAD_'))}><ContabilidadPage /></PermissionGate>} />
        </Route>
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
