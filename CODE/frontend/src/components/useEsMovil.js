import { useEffect, useState } from 'react';

// true mientras la pantalla mide menos de 576 px (celular), igual que el punto de corte "sm" de Bootstrap (HU-97).
const CONSULTA = '(max-width: 575.98px)';

export default function useEsMovil() {
  const [movil, setMovil] = useState(() => typeof window !== 'undefined' && window.matchMedia(CONSULTA).matches);
  useEffect(() => {
    const mq = window.matchMedia(CONSULTA);
    const alCambiar = () => setMovil(mq.matches);
    alCambiar();
    mq.addEventListener('change', alCambiar);
    return () => mq.removeEventListener('change', alCambiar);
  }, []);
  return movil;
}
