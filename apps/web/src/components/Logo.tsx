/** Wordmark: "Prism" in the surrounding text colour, "Go" in the action colour. */
export function Logo({ className = '' }: { className?: string }) {
  return (
    <span className={`font-extrabold tracking-tight ${className}`}>
      Prism<span className="text-action">Go</span>
    </span>
  );
}
