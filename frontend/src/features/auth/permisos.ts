/**
 * Regla pura de visibilidad por permisos. Solo decide qué mostrar en la interfaz:
 * el backend vuelve a autorizar cada operación con @PreAuthorize.
 */
export const tienePermisos = (
  otorgados: readonly string[] | undefined,
  requeridos: readonly string[],
  requireAll = false,
): boolean => {
  const set = new Set(otorgados ?? [])
  return requireAll ? requeridos.every((p) => set.has(p)) : requeridos.some((p) => set.has(p))
}
