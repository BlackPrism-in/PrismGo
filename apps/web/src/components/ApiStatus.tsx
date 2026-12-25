import { useQuery } from '@tanstack/react-query';
import { getHealth } from '../lib/api';

/** Silent while everything works; says what is affected when it doesn't. */
export function ApiStatus() {
  const { data, isLoading, isError } = useQuery({
    queryKey: ['health'],
    queryFn: getHealth,
    refetchInterval: 30_000,
  });
  if (isLoading || data?.status === 'ok') return null;

  const text =
    isError || !data
      ? "Can't reach PrismGo. What you see may be out of date; new changes won't save until it's back."
      : data.db !== 'up'
        ? "PrismGo can't save changes right now. Try again in a few minutes."
        : 'Live updates and alerts are delayed. Requests and approvals still work.';
  return (
    <p
      role="status"
      className="mb-5 rounded-md bg-wait-soft px-4 pt-3 pb-2.5 font-semibold text-wait"
    >
      {text}
    </p>
  );
}
