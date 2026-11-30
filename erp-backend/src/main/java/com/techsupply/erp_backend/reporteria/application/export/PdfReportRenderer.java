package com.techsupply.erp_backend.reporteria.application.export;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.font.PDType0Font;
import org.springframework.stereotype.Component;

/** PDF de texto monoespaciado (DejaVu Sans Mono incluida en recursos), 60 líneas de 95 columnas por página. */
@Component
public class PdfReportRenderer implements ReportRenderer {
    private static final int COLUMNAS = 95;
    private static final int LINEAS_POR_PAGINA = 60;

    @Override public String formato() { return "pdf"; }
    @Override public String contentType() { return "application/pdf"; }

    @Override
    public byte[] render(List<List<String>> filas) throws IOException {
        try (var doc = new PDDocument(); var out = new ByteArrayOutputStream();
             var fontStream = getClass().getResourceAsStream("/reporting/DejaVuSansMono.ttf")) {
            var font = PDType0Font.load(doc, Objects.requireNonNull(fontStream));
            var lines = new ArrayList<String>();
            lines.add("TechSupply - Reporte (pagina de consulta seleccionada)");
            for (var fila : filas) {
                String safe = representable(font, String.join(": ", fila).replaceAll("[\\p{Cntrl}]", " "));
                for (int offset = 0; offset < safe.length(); offset += COLUMNAS)
                    lines.add(safe.substring(offset, Math.min(offset + COLUMNAS, safe.length())));
            }
            for (int start = 0; start < lines.size(); start += LINEAS_POR_PAGINA) {
                var page = new PDPage();
                doc.addPage(page);
                try (var stream = new PDPageContentStream(doc, page)) {
                    stream.beginText();
                    stream.setFont(font, 9);
                    stream.setLeading(12);
                    stream.newLineAtOffset(35, 750);
                    for (int i = start; i < Math.min(start + LINEAS_POR_PAGINA, lines.size()); i++) {
                        stream.showText(lines.get(i));
                        stream.newLine();
                    }
                    stream.endText();
                }
            }
            doc.save(out);
            return out.toByteArray();
        }
    }

    /** Sustituye por {@code [U+xxxx]} los caracteres que la fuente no puede codificar. */
    private static String representable(PDType0Font font, String value) {
        StringBuilder safe = new StringBuilder();
        value.codePoints().forEach(cp -> {
            try {
                font.encode(new String(Character.toChars(cp)));
                safe.appendCodePoint(cp);
            } catch (IOException | IllegalArgumentException e) {
                safe.append("[U+").append(Integer.toHexString(cp)).append(']');
            }
        });
        return safe.toString();
    }
}
