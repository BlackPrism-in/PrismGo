import { useLayoutEffect, useRef, type RefObject } from 'react';

/** Places a marker under the chosen child, so it slides when the choice changes. */
export function useSlidingMark(selector: string): RefObject<HTMLDivElement | null> {
  const ref = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    const box = ref.current;
    if (!box) return;
    const place = () => {
      const on = box.querySelector<HTMLElement>(selector);
      box.style.setProperty('--mark-x', `${on?.offsetLeft ?? 0}px`);
      box.style.setProperty('--mark-w', `${on?.offsetWidth ?? 0}px`);
      box.style.setProperty('--mark-on', on ? '1' : '0');
    };
    place();
    // In place from the start; only later changes slide.
    const settled = requestAnimationFrame(() => box.classList.add('mark-ready'));
    if (typeof ResizeObserver === 'undefined') return () => cancelAnimationFrame(settled);
    const resized = new ResizeObserver(place);
    resized.observe(box);
    return () => {
      cancelAnimationFrame(settled);
      resized.disconnect();
    };
  });
  return ref;
}
