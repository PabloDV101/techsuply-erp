# Interfaz web TechSupply ERP

Aplicación React/TypeScript con Vite. El backend requerido es la API TechSupply en `/api/v1`.

## Desarrollo

```bash
npm ci
npm run dev
```

Vite reenvía `/api` a `http://127.0.0.1:8080`. Configura `BACKEND_PROXY_TARGET` para cambiar el destino del proxy. `VITE_API_URL` permite definir una URL base distinta.

```bash
npm run lint    # oxlint
npm test        # Vitest: funciones puras (permisos, formato, estados, líneas, errores HTTP)
npm run build   # typecheck + build de producción en dist/
```

## Organización

- `features/<módulo>/`: páginas y diálogos; se cargan bajo demanda con `React.lazy` desde `App.tsx`.
- `shared/`: componentes reutilizables (`CrudPage`, `DataTable`, `LineasForm`, `EstadoChip`) y lógica pura probada (`estados.ts`, `lineas.ts`, `format.ts`, `api.ts`).
- `api/http.ts`: cliente Axios con token Bearer y traducción de `ApiError` a mensajes.
- `config/contract.ts`: rutas de la API y permisos; `features/auth/permisos.ts` decide la visibilidad (el backend vuelve a autorizar).
- Formato numérico único es-MX (`1,234.56`).

Consulta la [guía de ejecución local](../docs/INSTALACION_Y_USO_LOCAL.md) y los [contratos API](../docs/api/README.md) para levantar servicios y conocer el alcance disponible.
