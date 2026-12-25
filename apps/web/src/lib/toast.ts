interface Toast {
  id: number;
  text: string;
  link?: { to: string; label: string };
}

let current: Toast | null = null;
let timer: ReturnType<typeof setTimeout> | undefined;
const listeners = new Set<() => void>();
const emit = () => listeners.forEach((l) => l());

/** Confirms what just happened, without stopping anyone. Replaces the previous one. */
export function toast(text: string, link?: Toast['link']): void {
  current = { id: (current?.id ?? 0) + 1, text, link };
  clearTimeout(timer);
  timer = setTimeout(() => {
    current = null;
    emit();
  }, 6000);
  emit();
}

export const currentToast = () => current;
export function onToast(listener: () => void): () => void {
  listeners.add(listener);
  return () => listeners.delete(listener);
}
