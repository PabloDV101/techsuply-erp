import { useEffect, useState } from 'react'

/** Devuelve el valor cuando deja de cambiar durante `ms`; evita una consulta por cada tecla. */
export function useDebounced<T>(value: T, ms = 300): T {
  const [settled, setSettled] = useState(value)
  useEffect(() => {
    const timer = window.setTimeout(() => setSettled(value), ms)
    return () => window.clearTimeout(timer)
  }, [value, ms])
  return settled
}
