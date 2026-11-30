package com.techsupply.erp_backend.reporteria.export;

import com.techsupply.erp_backend.reporteria.application.export.*;
import java.nio.charset.StandardCharsets;
import java.util.List;
import org.apache.pdfbox.Loader;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import java.io.ByteArrayInputStream;
import org.junit.jupiter.api.Test;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class ReportRendererTest {
    private static final List<List<String>> FILAS = List.of(
        List.of("campo", "valor"), List.of("resultado.total", "1500.00"),
        List.of("cliente", "=HYPERLINK(\"x\")"), List.of("nota", "dice \"hola\" ✓"));

    @Test void laFabricaResuelveCadaFormatoYRechazaDesconocidos() {
        var factory = new ReportRendererFactory(List.of(new CsvReportRenderer(), new XlsxReportRenderer(), new PdfReportRenderer()));
        assertThat(factory.para("csv")).get().isInstanceOf(CsvReportRenderer.class);
        assertThat(factory.para("xlsx")).get().isInstanceOf(XlsxReportRenderer.class);
        assertThat(factory.para("pdf")).get().isInstanceOf(PdfReportRenderer.class);
        assertThat(factory.para("docx")).isEmpty();
        assertThat(factory.para(null)).isEmpty();
    }

    @Test void laFabricaRechazaFormatosDuplicadosAlArrancar() {
        assertThatThrownBy(() -> new ReportRendererFactory(List.of(new CsvReportRenderer(), new CsvReportRenderer())))
            .isInstanceOf(IllegalStateException.class);
    }

    @Test void csvEscapaComillasYNeutralizaFormulas() {
        String csv = new String(new CsvReportRenderer().render(FILAS), StandardCharsets.UTF_8);
        assertThat(csv).startsWith("\"campo\",\"valor\"\r\n")
            .contains("\"cliente\",\"'=HYPERLINK(\"\"x\"\")\"\r\n")
            .contains("\"nota\",\"dice \"\"hola\"\" ✓\"\r\n")
            .endsWith("\r\n");
    }

    @Test void xlsxConservaLasCeldasComoTexto() throws Exception {
        byte[] bytes = new XlsxReportRenderer().render(FILAS);
        try (var book = new XSSFWorkbook(new ByteArrayInputStream(bytes))) {
            var sheet = book.getSheet("Reporte");
            assertThat(sheet.getRow(1).getCell(1).getStringCellValue()).isEqualTo("1500.00");
            assertThat(sheet.getRow(2).getCell(1).getStringCellValue()).isEqualTo("=HYPERLINK(\"x\")");
        }
    }

    @Test void pdfGeneraDocumentoLegibleIncluyendoCaracteresNoRepresentables() throws Exception {
        byte[] bytes = new PdfReportRenderer().render(List.of(List.of("emoji", "😀 total")));
        assertThat(new String(bytes, 0, 5, StandardCharsets.US_ASCII)).isEqualTo("%PDF-");
        try (var doc = Loader.loadPDF(bytes)) {
            assertThat(doc.getNumberOfPages()).isEqualTo(1);
        }
    }
}
