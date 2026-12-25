/** "on_trip" → "on trip" for status badges and selects. */
export const statusLabel = (s: string) => s.replace('_', ' ');

export const sentence = (s: string) => s.charAt(0).toUpperCase() + s.slice(1);

const IST = 'Asia/Kolkata';

/** "Tue 20 Oct, 9:30 am" in India time. */
export function formatDateTime(iso: string): string {
  return new Date(iso).toLocaleString('en-IN', {
    timeZone: IST,
    weekday: 'short',
    day: 'numeric',
    month: 'short',
    hour: 'numeric',
    minute: '2-digit',
  });
}

export function formatTime(iso: string): string {
  return new Date(iso).toLocaleTimeString('en-IN', {
    timeZone: IST,
    hour: 'numeric',
    minute: '2-digit',
  });
}

const dayKey = (d: Date) => d.toLocaleDateString('en-CA', { timeZone: IST });

/** "Today", "Tomorrow", "Yesterday" or "Sat 26 Dec", in India time. */
export function formatDay(iso: string, now = Date.now()): string {
  const key = dayKey(new Date(iso));
  const at = (offset: number) => dayKey(new Date(now + offset * 24 * 60 * 60 * 1000));
  if (key === at(0)) return 'Today';
  if (key === at(1)) return 'Tomorrow';
  if (key === at(-1)) return 'Yesterday';
  return new Date(iso)
    .toLocaleDateString('en-IN', {
      timeZone: IST,
      weekday: 'short',
      day: 'numeric',
      month: 'short',
    })
    .replace(',', '');
}

/** "5 min ago", "2 h ago", else a date. */
export function timeAgo(iso: string, now = Date.now()): string {
  const mins = Math.round((now - Date.parse(iso)) / 60_000);
  if (mins < 1) return 'just now';
  if (mins < 60) return `${mins} min ago`;
  const hours = Math.round(mins / 60);
  if (hours < 24) return `${hours} h ago`;
  return formatDateTime(iso);
}

/** ISO → value for <input type="datetime-local"> in the browser's time zone. */
export function toLocalInput(iso: string): string {
  const d = new Date(iso);
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

/** <input type="datetime-local"> value → ISO (interpreted in the browser's time zone). */
export function fromLocalInput(value: string): string {
  return new Date(value).toISOString();
}
