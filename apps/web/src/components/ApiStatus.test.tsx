import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor } from '@testing-library/react';
import { afterEach, expect, it, vi } from 'vitest';
import { ApiStatus } from './ApiStatus';

function renderWithHealth(response: () => Promise<Response>) {
  const fetchMock = vi.fn().mockImplementation(response);
  vi.stubGlobal('fetch', fetchMock);
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  render(
    <QueryClientProvider client={client}>
      <ApiStatus />
    </QueryClientProvider>,
  );
  return fetchMock;
}
const health = (db: string, redis: string, status: number) => async () =>
  new Response(JSON.stringify({ status: status === 200 ? 'ok' : 'degraded', db, redis }), {
    status,
  });

afterEach(() => vi.unstubAllGlobals());

it('says nothing when everything works', async () => {
  const fetchMock = renderWithHealth(health('up', 'up', 200));
  await waitFor(() => expect(fetchMock).toHaveBeenCalled());
  await new Promise((r) => setTimeout(r, 20));
  expect(screen.queryByRole('status')).not.toBeInTheDocument();
});

it('says what still works when only live updates are down', async () => {
  renderWithHealth(health('up', 'down', 503));
  expect(await screen.findByRole('status')).toHaveTextContent('Requests and approvals still work');
});

it('warns that changes will not save when the database is down', async () => {
  renderWithHealth(health('down', 'up', 503));
  expect(await screen.findByRole('status')).toHaveTextContent("can't save changes");
});

it('warns when PrismGo cannot be reached', async () => {
  renderWithHealth(() => Promise.reject(new TypeError('network')));
  expect(await screen.findByRole('status')).toHaveTextContent("Can't reach PrismGo");
});
