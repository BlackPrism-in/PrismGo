import { plateText } from '../lib/trip';

/**
 * The vehicle's number plate, drawn like the real thing, because that is what people
 * look for at the gate. Same in light and dark: a plate is always white.
 */
export function Plate({ regNo, size = 'md' }: { regNo: string; size?: 'sm' | 'md' | 'lg' }) {
  const s = {
    sm: 'text-xs h-6 border',
    md: 'text-sm h-7 border-[1.5px]',
    lg: 'text-lg h-10 border-2',
  }[size];
  return (
    <span
      role="img"
      aria-label={`Number plate ${regNo}`}
      className={`inline-flex items-stretch overflow-hidden rounded-sm border-[#1b1b1b] bg-white font-bold whitespace-nowrap text-[#1b1b1b] ${s}`}
    >
      <span aria-hidden className="flex w-[0.55em] bg-[#1d4f9e]" />
      <span aria-hidden className="flex items-center px-[0.5em] pt-[0.14em] tracking-[0.04em]">
        {plateText(regNo)}
      </span>
    </span>
  );
}
