# Presentación ejecutiva — TechSupply Solutions ERP

Guion para la presentación final (≈20 min). Cada sección corresponde a una diapositiva o bloque de la demo.

## 1. Problema y objetivo (2 min)
- Distribuidora de componentes electrónicos con más de 80 empleados y tres sedes que opera con hojas de cálculo, un sistema contable aislado e inventario en papel.
- Consecuencias: datos duplicados, sobreventa, conciliación manual y reportes quincenales.
- **Objetivo:** un ERP web que integre compras, inventario, ventas y contabilidad en una sola base de datos, con trazabilidad y control de acceso.

## 2. Solución en cifras (1 min)
| | |
|---|---|
| Módulos operativos | 7 de la rúbrica: seguridad, gestión maestra, compras, inventario, ventas, contabilidad y reportería |
| API | 41 controladores, 161 endpoints REST documentados en OpenAPI |
| Base de datos | 56 tablas, 129 claves foráneas, 224 restricciones `CHECK`, 25 migraciones |
| Calidad | 564 pruebas backend + 23 frontend, todas en verde; 96,7 % de cobertura de líneas combinada (45,8 % solo unitarias) |
| Rendimiento | 200 usuarios concurrentes: 0 errores, p95 < 1,6 s |
| Requisitos | 80 % de los requisitos de los 7 módulos completos (85 % contando parciales) |

## 3. Arquitectura (3 min) — ver [SAD](SAD_TechSupply_Solutions.md)
- **Monolito modular en 5 capas** ([diagrama](diagramas-renderizados/4-desarrollo/00-capas.svg)): React → API REST → servicios de negocio → repositorios → PostgreSQL.
- **4+1 vistas** documentadas con 46 diagramas UML organizados por vista (casos de uso, clases, estados, actividades, secuencias, componentes, paquetes y despliegue).
- **9 componentes reutilizables:** autenticación, búsqueda/paginación, reportería, auditoría, notificaciones, validación, CRUD, folios y cálculo de importes.
- **Patrones:** MVC, Repository/DAO, Factory (folios, exportadores), Strategy (CSV/XLSX/PDF), Facade, Puertos y adaptadores, Observer tras *commit*, Chain of Responsibility (seguridad) y modelo de dominio con transiciones de estado.

### Decisiones justificadas
| Decisión | Por qué |
|---|---|
| Monolito modular (no microservicios) | Las operaciones cruzan inventario, ventas y contabilidad y deben ser atómicas; el equipo es pequeño |
| Token opaco guardado como hash (no JWT) | Permite cerrar sesión y desactivar usuarios de inmediato |
| Autorización en el servidor por permiso | Ocultar botones no es seguridad; la API rechaza llamadas directas sin permiso |
| Reglas también en la base de datos | Las restricciones y triggers protegen la integridad aunque falle el código |
| Idempotencia en documentos | Un reintento de red nunca duplica pedidos, facturas ni asientos |

## 4. Demostración en vivo (10 min)
Preparación: [Manual técnico §2](MANUAL_TECNICO.md#2-instalación-del-ambiente-de-desarrollo), administrador inicial, `database/demo_seed.sql` y `database/demo_datos_prueba.sql` (5 meses de historia para que dashboard y reportes tengan datos); crea un segundo usuario aprobador.

1. **Login y permisos:** entra como comprador; muestra que solo ve sus módulos.
2. **Compra:** crea una OC → envía a aprobación → intenta aprobarla tú mismo (mensaje *"El aprobador debe ser distinto del creador"*) → el aprobador ve la notificación y aprueba → registra una recepción parcial y luego la total.
3. **Inventario:** existencias y movimiento de entrada; alerta de stock bajo.
4. **Venta:** cotización → aceptada → pedido → confirmar (reserva) → intenta un pedido mayor al disponible (rechazado) → despacho → factura.
5. **Contabilidad:** asientos generados automáticamente, balance de prueba y estados financieros.
6. **Reportería:** dashboard, ABC/rotación y exportación a Excel o PDF.
7. **Auditoría:** muestra los eventos de toda la demo, incluidos los accesos denegados.

## 5. Calidad y pruebas (2 min) — ver [plan y reporte](pruebas/PLAN_Y_REPORTE_PRUEBAS.md)
- Pruebas de integración con PostgreSQL real (Testcontainers), incluida concurrencia: dos reservas simultáneas no sobrevenden.
- Integración continua en GitHub Actions.
- Defectos encontrados en la auditoría final y corregidos: mensajes de error genéricos, formato numérico ambiguo (`23,000,00`), estados sin etiqueta, notificaciones sin conectar y contraseña por defecto en la configuración.

## 6. Lecciones aprendidas (1 min)
- Diseñar primero el modelo de datos y sus restricciones evitó inconsistencias entre módulos.
- Probar contra la base real detectó problemas de bloqueos que los *mocks* no habrían mostrado.
- Documentar el alcance con honestidad (implementado / parcial / pendiente) facilitó priorizar.
- Los mensajes de error son parte de la experiencia de usuario: un 409 genérico no ayuda a nadie.
- Repartir el trabajo por módulos con contratos OpenAPI permitió avanzar en paralelo.

## 7. Trabajo futuro (1 min)
1. RR. HH. y nómina (diseño ya documentado) y costos de personal.
2. Requisiciones automáticas por stock mínimo y devoluciones a proveedor.
3. Crédito de clientes y portal de autoservicio.
4. Notificaciones por correo, Swagger UI integrado, respaldos automatizados y despliegue con TLS.
5. Seguir subiendo la cobertura unitaria aislada (hoy 45,8 %) en los servicios que no dependen de la base.
