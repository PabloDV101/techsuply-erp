package com.techsupply.erp_backend.reporteria.application.export;

import java.io.IOException;
import java.util.List;

/**
 * Estrategia de formato de exportación (patrón Strategy). Cada implementación convierte la misma
 * tabla de pares {@code campo, valor} a un formato de archivo. Agregar un formato nuevo solo requiere
 * registrar otra implementación como bean; {@link ReportRendererFactory} la descubre automáticamente.
 */
public interface ReportRenderer {
    /** Identificador público del formato, tal como llega en el parámetro {@code format}. */
    String formato();

    /** Valor del encabezado HTTP {@code Content-Type}. */
    String contentType();

    /** Genera el archivo. La primera fila es el encabezado. */
    byte[] render(List<List<String>> filas) throws IOException;
}
