package com.techsupply.erp_backend.reporteria.application.export;

import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Component;

/**
 * Fábrica de estrategias de exportación (patrón Factory). Spring inyecta todas las implementaciones
 * de {@link ReportRenderer}; la fábrica las indexa por formato y rechaza formatos duplicados al arrancar.
 */
@Component
public class ReportRendererFactory {
    private final Map<String, ReportRenderer> porFormato;

    public ReportRendererFactory(List<ReportRenderer> renderers) {
        this.porFormato = renderers.stream()
            .collect(Collectors.toUnmodifiableMap(ReportRenderer::formato, Function.identity()));
    }

    public Optional<ReportRenderer> para(String formato) {
        return Optional.ofNullable(formato).map(porFormato::get);
    }
}
