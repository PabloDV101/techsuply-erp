package com.techsupply.erp_backend.reporteria.application.export;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.List;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.stereotype.Component;

/** Libro Excel de una hoja con encabezado inmovilizado. Las celdas se escriben como texto. */
@Component
public class XlsxReportRenderer implements ReportRenderer {
    @Override public String formato() { return "xlsx"; }
    @Override public String contentType() { return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"; }

    @Override
    public byte[] render(List<List<String>> filas) throws IOException {
        try (var book = new XSSFWorkbook(); var out = new ByteArrayOutputStream()) {
            var sheet = book.createSheet("Reporte");
            int n = 0;
            for (var fila : filas) {
                var line = sheet.createRow(n++);
                for (int i = 0; i < fila.size(); i++) line.createCell(i).setCellValue(fila.get(i));
            }
            sheet.setColumnWidth(0, 65 * 256);
            sheet.setColumnWidth(1, 70 * 256);
            sheet.createFreezePane(0, 1);
            book.write(out);
            return out.toByteArray();
        }
    }
}
