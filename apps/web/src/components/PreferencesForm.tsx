import {
  setPreferences,
  usePreferences,
  type MapChoice,
  type ThemeChoice,
} from '../lib/preferences';
import { Suggestions } from './ui';

const THEME: Record<ThemeChoice, string> = {
  device: 'Same as device',
  light: 'Light',
  dark: 'Dark',
};
const MAP: Record<MapChoice, string> = { app: 'Same as app', light: 'Light', dark: 'Dark' };

/** Changes apply as they are picked, so there is nothing to save. */
export function PreferencesForm() {
  const { theme, map } = usePreferences();
  return (
    <div className="space-y-5">
      <Choice
        label="App colours"
        options={THEME}
        value={theme}
        onPick={(theme) => setPreferences({ theme })}
      />
      <Choice
        label="Map colours"
        options={MAP}
        value={map}
        onPick={(map) => setPreferences({ map })}
      />
      <p className="text-xs text-fg-3">Remembered on this device only.</p>
    </div>
  );
}

function Choice<T extends string>({
  label,
  options,
  value,
  onPick,
}: {
  label: string;
  options: Record<T, string>;
  value: T;
  onPick: (v: T) => void;
}) {
  const keys = Object.keys(options) as T[];
  return (
    <div>
      <p className="mb-2 font-semibold">{label}</p>
      <Suggestions
        label={label}
        options={keys.map((k) => options[k])}
        value={options[value]}
        onPick={(text) => onPick(keys.find((k) => options[k] === text)!)}
      />
    </div>
  );
}
