package com.techsupply.erp_backend.arquitectura;

import java.lang.reflect.Constructor;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.lang.reflect.Parameter;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Stream;
import org.junit.jupiter.api.DynamicTest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestFactory;
import org.mockito.Mockito;
import org.springframework.beans.factory.config.BeanDefinition;
import org.springframework.context.annotation.ClassPathScanningCandidateComponentProvider;
import org.springframework.core.annotation.AnnotatedElementUtils;
import org.springframework.core.type.filter.AnnotationTypeFilter;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.fail;

/**
 * Regla de arquitectura de la capa API: los controladores solo dependen de servicios de aplicación
 * (nunca de repositorios ni de infraestructura) y cada endpoint delega en ellos.
 */
class ControladoresDelgadosTest {
    private static final String BASE = "com.techsupply.erp_backend";

    static List<Class<?>> controladores() {
        var scanner = new ClassPathScanningCandidateComponentProvider(false);
        scanner.addIncludeFilter(new AnnotationTypeFilter(RestController.class));
        List<Class<?>> result = new ArrayList<>();
        for (BeanDefinition bd : scanner.findCandidateComponents(BASE)) {
            if (bd.getBeanClassName().contains("Test")) continue; // controladores auxiliares de otras pruebas
            try { result.add(Class.forName(bd.getBeanClassName())); }
            catch (ClassNotFoundException e) { throw new IllegalStateException(e); }
        }
        return result;
    }

    @Test void existenTodosLosControladoresEsperados() {
        assertThat(controladores()).hasSizeGreaterThanOrEqualTo(40);
    }

    @Test void controladoresDependenSoloDeServiciosDeAplicacion() {
        for (Class<?> c : controladores()) {
            for (Class<?> dep : c.getDeclaredConstructors()[0].getParameterTypes()) {
                String pkg = dep.getPackageName();
                assertThat(pkg).as("%s depende de %s", c.getSimpleName(), dep.getName())
                    .doesNotContain(".infrastructure.persistence").doesNotContain(".domain.model");
                assertThat(pkg.contains(".application") || pkg.contains(".security.application") || dep.getSimpleName().equals("AuthErrorWriter"))
                    .as("%s debe usar un servicio de aplicación, no %s", c.getSimpleName(), dep.getName()).isTrue();
            }
        }
    }

    @TestFactory
    Stream<DynamicTest> cadaEndpointDelegaEnSuServicio() {
        return controladores().stream().flatMap(c -> Arrays.stream(c.getDeclaredMethods())
            .filter(m -> AnnotatedElementUtils.hasAnnotation(m, RequestMapping.class))
            .map(m -> DynamicTest.dynamicTest(c.getSimpleName() + "." + m.getName(), () -> verificarDelegacion(c, m))));
    }

    private static void verificarDelegacion(Class<?> controller, Method method) throws Exception {
        Constructor<?> ctor = controller.getDeclaredConstructors()[0];
        Object[] deps = Arrays.stream(ctor.getParameterTypes())
            .map(t -> Mockito.mock(t, Mockito.RETURNS_MOCKS)).toArray();
        Object instance = ctor.newInstance(deps);
        method.setAccessible(true);
        try {
            method.invoke(instance, Arrays.stream(method.getParameters()).map(ControladoresDelgadosTest::valorPorDefecto).toArray());
        } catch (InvocationTargetException ex) {
            fail("El endpoint %s.%s lanzó %s", controller.getSimpleName(), method.getName(), ex.getCause());
        }
        long invocaciones = Arrays.stream(deps).mapToLong(d -> Mockito.mockingDetails(d).getInvocations().size()).sum();
        assertThat(invocaciones).as("%s.%s debe delegar en un servicio", controller.getSimpleName(), method.getName()).isPositive();
    }

    private static Object valorPorDefecto(Parameter p) {
        return valor(p.getType(), p.getName());
    }

    /** Valores válidos y neutros según el tipo y el nombre del parámetro (filtros, paginación, DTO). */
    private static Object valor(Class<?> t, String nombre) {
        String n = nombre.toLowerCase(java.util.Locale.ROOT);
        if (t == int.class || t == Integer.class) return n.equals("size") ? 20 : 0;
        if (t == long.class || t == Long.class) return 1L;
        if (t == short.class || t == Short.class) return (short) 1;
        if (t == boolean.class || t == Boolean.class) return true;
        if (t == java.math.BigDecimal.class) return java.math.BigDecimal.ONE;
        if (t == java.time.LocalDate.class) return java.time.LocalDate.of(2026, 11, 1);
        if (t == java.time.Instant.class) return java.time.Instant.parse("2026-11-01T00:00:00Z");
        if (t == java.util.Set.class) return java.util.Set.of();
        if (t == java.util.List.class) return java.util.List.of();
        if (t == String.class) {
            if (n.contains("activ")) return "true";
            if (n.equals("direction")) return "asc";
            if (n.equals("sort")) return null;
            if (n.equals("report")) return "inventory/low-stock";
            if (n.equals("format")) return "csv";
            return null;
        }
        if (t.isRecord()) {
            var componentes = t.getRecordComponents();
            Object[] args = Arrays.stream(componentes).map(c -> valor(c.getType(), c.getName())).toArray();
            try {
                Constructor<?> canonical = t.getDeclaredConstructor(Arrays.stream(componentes).map(c -> c.getType()).toArray(Class[]::new));
                canonical.setAccessible(true);
                return canonical.newInstance(args);
            } catch (ReflectiveOperationException | RuntimeException e) {
                return null;
            }
        }
        if (t.isEnum()) return t.getEnumConstants()[0];
        return null;
    }
}
