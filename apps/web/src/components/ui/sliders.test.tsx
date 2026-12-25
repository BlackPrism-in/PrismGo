import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { expect, it, vi } from 'vitest';
import { PeopleSlider, Segmented, SlideToConfirm, TimeSlider } from './sliders';

it('confirms on a click or Enter, once, without any dragging', async () => {
  let finish = () => {};
  const onConfirm = vi.fn(() => new Promise<void>((r) => (finish = r)));
  render(<SlideToConfirm label="Approve" busyLabel="Approving…" onConfirm={onConfirm} />);
  const button = screen.getByRole('button', { name: 'Approve' });
  fireEvent.click(button);
  fireEvent.click(button);
  await waitFor(() => expect(onConfirm).toHaveBeenCalledTimes(1));
  expect(button).toHaveTextContent('Approving…');
  finish();
  // Still on screen afterwards means it can be tried again.
  await waitFor(() => expect(button).toHaveTextContent('Approve'));
});

it('does not confirm when the car is let go half way', () => {
  const onConfirm = vi.fn();
  render(<SlideToConfirm label="Approve" busyLabel="Approving…" onConfirm={onConfirm} />);
  const button = screen.getByRole('button');
  Object.defineProperty(button, 'clientWidth', { value: 356 });
  button.setPointerCapture = () => {};
  fireEvent.pointerDown(button, { button: 0, clientX: 20 });
  fireEvent.pointerMove(button, { clientX: 150 });
  fireEvent.pointerUp(button);
  fireEvent.click(button);
  expect(onConfirm).not.toHaveBeenCalled();
});

it('never picks a time that has passed', () => {
  const onChange = vi.fn();
  render(<TimeSlider label="Pickup time" value="16:00" earliest="14:50" onChange={onChange} />);
  const slider = screen.getByRole('slider', { name: 'Pickup time' });
  expect(slider).toHaveAttribute('aria-valuetext', '4:00 pm');
  fireEvent.change(slider, { target: { value: '8' } });
  expect(onChange).toHaveBeenLastCalledWith('15:00');
  fireEvent.change(slider, { target: { value: '70' } });
  expect(onChange).toHaveBeenLastCalledWith('17:30');
});

it('shows a big group as all seats full', () => {
  render(<PeopleSlider value={40} onChange={() => {}} />);
  const slider = screen.getByRole('slider', { name: 'People travelling' });
  expect(slider).toHaveValue('12');
  expect(slider).toHaveAttribute('aria-valuetext', '40');
});

it('says which segment is on', () => {
  const onPick = vi.fn();
  const options = [
    { id: 'one', label: 'One way' },
    { id: 'round', label: 'Round trip' },
  ] as const;
  render(<Segmented label="Coming back?" options={options} value="one" onPick={onPick} />);
  expect(screen.getByRole('button', { name: 'One way' })).toHaveAttribute('aria-pressed', 'true');
  fireEvent.click(screen.getByRole('button', { name: 'Round trip' }));
  expect(onPick).toHaveBeenCalledWith('round');
});
