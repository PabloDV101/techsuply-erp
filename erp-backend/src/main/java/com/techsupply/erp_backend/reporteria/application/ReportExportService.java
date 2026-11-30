package com.techsupply.erp_backend.reporteria.application;

import com.techsupply.erp_backend.audit.application.*;
import com.techsupply.erp_backend.contabilidad.application.*;
import com.techsupply.erp_backend.compras.application.FacturacionProveedorReportService;
import com.techsupply.erp_backend.ventas.application.FacturacionVentaReportService;
import com.techsupply.erp_backend.inventario.application.AlertaStockService;
import com.techsupply.erp_backend.reporteria.application.export.ReportRenderer;
import com.techsupply.erp_backend.reporteria.application.export.ReportRendererFactory;
import java.io.IOException;
import java.util.*;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.*;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.*;

@Service
public class ReportExportService {
    private final AnalyticalReportsService reports; private final ReportingPoliciesService policies;
    private final DashboardService dashboard; private final AuditTrail audit; private final ObjectMapper json;
    private final EstadosFinancierosService financial; private final ReportesContablesService accounting;
    private final FacturacionProveedorReportService purchases; private final FacturacionVentaReportService sales;
    private final ResultadoFinancieroService result; private final AlertaStockService stock;
    private final ReportRendererFactory renderers;
    private final Map<String, ReportSource> fuentes;
    public ReportExportService(AnalyticalReportsService reports,ReportingPoliciesService policies,DashboardService dashboard,
        AuditTrail audit,ObjectMapper json,EstadosFinancierosService financial,ReportesContablesService accounting,
        FacturacionProveedorReportService purchases,FacturacionVentaReportService sales,ResultadoFinancieroService result,AlertaStockService stock,
        ReportRendererFactory renderers) {
        this.renderers=renderers;
        this.reports=reports;this.policies=policies;this.dashboard=dashboard;this.audit=audit;this.json=json;
        this.financial=financial;this.accounting=accounting;this.purchases=purchases;this.sales=sales;this.result=result;this.stock=stock;
        this.fuentes=registrarFuentes();
    }
    public record File(byte[] bytes,String contentType,String filename) {}

    /** Fuente de datos de un reporte: recibe filtros y periodo y devuelve el objeto a exportar. */
    @FunctionalInterface
    private interface ReportSource { Object consultar(AnalyticalReportsService.Filter filter, Long periodId); }

    /**
     * Registro inmutable de reportes exportables (sustituye un switch extenso). Cada fuente invoca al
     * servicio propietario a través de su proxy de Spring, de modo que se aplican sus propios
     * {@code @PreAuthorize}: exportar nunca concede más acceso que consultar el reporte por la API.
     */
    private Map<String, ReportSource> registrarFuentes() {
        return Map.ofEntries(
            Map.entry("dashboard", (f, p) -> dashboard.consultar(f.from(), f.to(), p)),
            Map.entry("inventory/low-stock", (f, p) -> reports.lowStock(f)),
            Map.entry("inventory/inactive-products", (f, p) -> reports.inactive(f)),
            Map.entry("inventory/turnover", (f, p) -> reports.turnover(f)),
            Map.entry("inventory/abc", (f, p) -> reports.abc(f)),
            Map.entry("sales/customer-profitability", (f, p) -> reports.profitability(f)),
            Map.entry("finance/operating-margin", (f, p) -> policies.margin(p)),
            Map.entry("finance/income-statement", (f, p) -> financial.resultados(p)),
            Map.entry("finance/balance-sheet", (f, p) -> financial.balance(p)),
            Map.entry("finance/cash-flow", (f, p) -> financial.flujo(p)),
            Map.entry("finance/trial-balance", (f, p) -> accounting.balancePrueba(p, f.page(), f.size(), f.sort(), f.direction())),
            Map.entry("finance/result-summary", (f, p) -> result.consultar(p)),
            Map.entry("purchases/invoiced", (f, p) -> purchases.consultar(f.from(), f.to())),
            Map.entry("sales/invoiced", (f, p) -> sales.consultar(f.from(), f.to())),
            Map.entry("inventory/low-stock-summary", (f, p) -> stock.resumir()));
    }

    @Transactional(isolation=Isolation.REPEATABLE_READ)
    @PreAuthorize("isAuthenticated()")
    public File export(String report,String format,AnalyticalReportsService.Filter filter,Long periodId) {
        ReportRenderer renderer = renderers.para(format)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST,"Formato no admitido"));
        if(report.startsWith("finance/") && (periodId==null || periodId<1)) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Periodo requerido");
        ReportSource source = fuentes.get(report);
        if (source == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,"Reporte no admitido");
        Object data = source.consultar(filter, periodId);
        var rows=new ArrayList<List<String>>(); rows.add(List.of("campo","valor"));rows.add(List.of("reporte",report));
        flatten("filtros",json.valueToTree(filter),rows);rows.add(List.of("periodId",periodId==null?"":periodId.toString()));
        flatten("resultado",json.valueToTree(data),rows);
        byte[] bytes;
        try { bytes = renderer.render(rows); }
        catch(IOException e) {throw new IllegalStateException("No se pudo generar el reporte",e);}
        audit.change(AuditAction.REPORT_FILE_GENERATED,null);
        return new File(bytes,renderer.contentType(),"reporte."+renderer.formato());
    }

    /** Aplana recursivamente un árbol JSON a filas {@code ruta, valor} (p. ej. {@code resultado.filas[0].total}). */
    private void flatten(String path,JsonNode node,List<List<String>> rows) {
        if(node.isObject()) {for(var entry:node.properties()) flatten(path+"."+entry.getKey(),entry.getValue(),rows);}
        else if(node.isArray()) {if(node.isEmpty()) rows.add(List.of(path,"[]"));else for(int i=0;i<node.size();i++) flatten(path+"["+i+"]",node.get(i),rows);}
        else rows.add(List.of(path,node.isNull()?"":node.isNumber()?node.decimalValue().toPlainString():node.asText()));
    }
}
