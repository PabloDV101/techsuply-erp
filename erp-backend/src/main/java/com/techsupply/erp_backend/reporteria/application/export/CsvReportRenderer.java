package com.techsupply.erp_backend.reporteria.application.export;

import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.stream.Collectors;
import org.springframework.stereotype.Component;

/** CSV RFC 4180 con protección contra inyección de fórmulas en hojas de cálculo. */
@Component
public class CsvReportRenderer implements ReportRenderer {
    @Override public String formato() { return "csv"; }
    @Override public String contentType() { return "text/csv;charset=UTF-8"; }

    @Override
    public byte[] render(List<List<String>> filas) {
        return filas.stream()
            .map(fila -> fila.stream().map(CsvReportRenderer::celda).collect(Collectors.joining(",")))
            .collect(Collectors.joining("\r\n", "", "\r\n"))
            .getBytes(StandardCharsets.UTF_8);
    }

    /** Función pura: neutraliza prefijos de fórmula (=,+,-,@,tab,CR,LF) y escapa comillas. */
    static String celda(String valor) {
        String v = valor;
        if (!v.isEmpty() && "=+-@\t\r\n".indexOf(v.charAt(0)) >= 0) v = "'" + v;
        return '"' + v.replace("\"", "\"\"") + '"';
    }
}
