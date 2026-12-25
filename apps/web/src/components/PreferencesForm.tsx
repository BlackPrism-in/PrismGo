import { MonitorSmartphone, Moon, Sun } from 'lucide-react';
import { setPreferences, usePreferences } from '../lib/preferences';
import { Segmented } from './ui/sliders';

/** Changes apply as they are picked, so there is nothing to save. */
export function PreferencesForm() {
  const { theme, map } = usePreferences();
  return (
    <div className="space-y-6">
      <div>
        <p className="mb-2 font-semibold">App colours</p>
        <Segmented
          label="App colours"
          value={theme}
          onPick={(v) => setPreferences({ theme: v })}
          options={[
            { id: 'device', label: 'Auto', icon: <MonitorSmartphone aria-hidden size={17} /> },
            { id: 'light', label: 'Light', icon: <Sun aria-hidden size={17} /> },
            { id: 'dark', label: 'Dark', icon: <Moon aria-hidden size={17} /> },
          ]}
        />
      </div>
      <div>
        <p className="mb-2 font-semibold">Map colours</p>
        <Segmented
          label="Map colours"
          value={map}
          onPick={(v) => setPreferences({ map: v })}
          options={[
            { id: 'app', label: 'Like the app' },
            { id: 'light', label: 'Light' },
            { id: 'dark', label: 'Dark' },
          ]}
        />
      </div>
      <p className="text-xs text-fg-3">
        Auto follows this device. Your choice is remembered on this device only.
      </p>
    </div>
  );
}
