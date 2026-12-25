/**
 * The mark and the name, for the green sign. The mark is a "P" drawn as a route that ends
 * at the drop-off square (same measurements as apps/mobile/tool/make_icon.py).
 */
export function Logo({ className = '' }: { className?: string }) {
  return (
    <span
      className={`inline-flex items-center gap-[0.36em] font-extrabold tracking-tight ${className}`}
    >
      <svg aria-hidden viewBox="11.5 8.5 25.75 32.5" className="h-[1.15em] w-auto shrink-0">
        <path
          d="M14.5 38V11.5H26a8.25 8.25 0 0 1 0 16.5"
          fill="none"
          stroke="currentColor"
          strokeWidth="6"
          strokeLinecap="round"
          strokeLinejoin="round"
        />
        <rect x="19.5" y="24" width="8" height="8" rx="1.6" className="fill-action" />
      </svg>
      <span>
        Prism<span className="text-action">Go</span>
      </span>
    </span>
  );
}
