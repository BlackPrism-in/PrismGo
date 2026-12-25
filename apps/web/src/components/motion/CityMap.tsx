import { useEffect, useRef, type RefObject } from 'react';
import { drawCity } from '../../lib/city';

/** Decoration: everything it shows is also said in words next to it. */
export function CityMap({
  progress,
  focus,
  className = '',
}: {
  /** 0 to 1 through the trip. Leave out to have the car drive by itself. */
  progress?: RefObject<number>;
  focus: (width: number) => [number, number];
  className?: string;
}) {
  const ref = useRef<HTMLCanvasElement>(null);
  const where = useRef(focus);
  useEffect(() => {
    const canvas = ref.current;
    if (!canvas || typeof IntersectionObserver === 'undefined') return;
    return drawCity(canvas, {
      progress: progress ? () => progress.current : null,
      focus: () => where.current(canvas.clientWidth),
    });
  }, [progress]);
  return <canvas ref={ref} aria-hidden className={`block h-full w-full ${className}`} />;
}
