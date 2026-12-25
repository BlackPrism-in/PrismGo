import { useState, type FormEvent } from 'react';
import { useRequestAction } from '../lib/queries';
import { splitPlace } from '../lib/trip';
import type { TripRequest } from '../lib/types';
import { Button, ErrorBanner, Modal, Suggestions, TextField } from './ui';
import { toast } from '../lib/toast';

export type Decision = 'approve' | 'reject' | 'cancel';

const COPY: Record<
  Decision,
  {
    title: string;
    label: string;
    hint: string;
    button: string;
    done: string;
    required: boolean;
    quick: string[];
  }
> = {
  approve: {
    title: 'Approve with a note',
    label: 'Comment',
    hint: 'Optional. The requester sees this.',
    button: 'Approve',
    done: 'Approved',
    required: false,
    quick: [],
  },
  reject: {
    title: 'Decline this trip',
    label: 'Reason',
    hint: 'The requester sees this.',
    button: 'Decline',
    done: 'Declined',
    required: true,
    quick: ['Please share a vehicle', 'Choose another time', 'Not for office work'],
  },
  cancel: {
    title: 'Cancel this trip',
    label: 'Reason',
    hint: 'Optional. Everyone involved sees this.',
    button: 'Cancel trip',
    done: 'Cancelled',
    required: false,
    quick: ['Plans changed', 'Meeting moved', 'Found another way'],
  },
};

/** Decline, cancel, or approve with a note. A plain approval needs no dialog. */
export function DecisionDialog({
  request,
  decision,
  onClose,
}: {
  request: TripRequest | null;
  decision: Decision;
  onClose: () => void;
}) {
  return (
    <Modal open={request !== null} title={COPY[decision].title} onClose={onClose}>
      {request && <DecisionForm request={request} decision={decision} onDone={onClose} />}
    </Modal>
  );
}

function DecisionForm({
  request,
  decision,
  onDone,
}: {
  request: TripRequest;
  decision: Decision;
  onDone: () => void;
}) {
  const copy = COPY[decision];
  const action = useRequestAction();
  const [text, setText] = useState('');

  function submit(e: FormEvent) {
    e.preventDefault();
    const field = decision === 'cancel' ? 'reason' : 'comment';
    action.mutate(
      {
        path: `/requests/${request.id}/${decision}`,
        body: text.trim() ? { [field]: text.trim() } : {},
      },
      {
        onSuccess: () => {
          toast(`${copy.done} ${request.code}`);
          onDone();
        },
      },
    );
  }

  return (
    <form onSubmit={submit} className="space-y-4">
      <p className="text-fg-2">
        {request.requester.name}, {splitPlace(request.pickup).name} to{' '}
        {splitPlace(request.drop).name} ({request.code})
      </p>
      <TextField
        label={copy.label}
        value={text}
        onChange={(e) => setText(e.target.value)}
        hint={copy.hint}
        required={copy.required}
        autoFocus
      />
      {copy.quick.length > 0 && (
        <Suggestions
          label="Common reasons"
          options={copy.quick}
          value={text.trim()}
          onPick={setText}
        />
      )}
      <ErrorBanner error={action.error} />
      <div className="flex justify-end gap-2">
        <Button variant="quiet" onClick={onDone}>
          Back
        </Button>
        <Button
          type="submit"
          variant={decision === 'approve' ? 'primary' : 'danger'}
          disabled={action.isPending || (copy.required && text.trim().length < 3)}
        >
          {action.isPending ? 'Saving…' : copy.button}
        </Button>
      </div>
    </form>
  );
}
