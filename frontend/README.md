# Interfaz web TechSupply ERP

Aplicación React/TypeScript con Vite. El backend requerido es la API TechSupply en `/api/v1`.

## Desarrollo

```bash
npm ci
npm run dev
```

Vite reenvía `/api` a `http://127.0.0.1:8080`. Configura `BACKEND_PROXY_TARGET` para cambiar el destino del proxy. `VITE_API_URL` permite definir una URL base distinta.

```bash
npm run lint
npm run build
```

Consulta la [guía de ejecución local](../docs/INSTALACION_Y_USO_LOCAL.md) y los [contratos API](../docs/api/README.md) para levantar servicios y conocer el alcance disponible.
