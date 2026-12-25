import { CircleCheck, History, LoaderCircle, MapPin } from 'lucide-react';
import { useEffect, useId, useRef, useState } from 'react';
import { ApiError, get } from '../lib/api';
import { splitPlace } from '../lib/trip';
import type { Place } from '../lib/types';
import { inputClass } from './ui';

/**
 * An address the user picks from search suggestions (API `/places/search`) or recent
 * places, so every pickup and drop is a real, located place. Typing alone is not accepted.
 */
export function PlaceInput({
  label,
  value,
  onChange,
  recent,
}: {
  label: string;
  value: Place | null;
  onChange: (place: Place | null) => void;
  recent: Place[];
}) {
  const id = useId();
  const [text, setText] = useState(value?.address ?? '');
  const [selected, setSelected] = useState<Place | null>(value);
  const [suggestions, setSuggestions] = useState<Place[]>([]);
  const [searching, setSearching] = useState(false);
  const [searched, setSearched] = useState(false);
  const [searchError, setSearchError] = useState<string | null>(null);
  const [focused, setFocused] = useState(false);
  const searchId = useRef(0);

  useEffect(() => {
    const query = text.trim();
    if (selected || query.length < 3) return;
    const current = ++searchId.current;
    const timer = setTimeout(() => {
      setSearching(true);
      get<Place[]>(`/places/search?q=${encodeURIComponent(query)}`)
        .then((places) => {
          if (current !== searchId.current) return;
          setSuggestions(places);
          setSearched(true);
        })
        .catch((err: unknown) => {
          if (current !== searchId.current) return;
          setSuggestions([]);
          setSearchError(
            err instanceof ApiError ? err.message : 'Address search failed. Try again.',
          );
        })
        .finally(() => current === searchId.current && setSearching(false));
    }, 400);
    return () => clearTimeout(timer);
  }, [text, selected]);

  function type(next: string) {
    setText(next);
    setSearched(false);
    setSearchError(null);
    if (next.trim().length < 3) setSuggestions([]);
    if (selected) {
      setSelected(null);
      onChange(null);
    }
  }

  function pick(place: Place) {
    searchId.current++;
    setText(place.address);
    setSelected(place);
    setSuggestions([]);
    setSearching(false);
    setSearched(false);
    setSearchError(null);
    onChange(place);
  }

  const query = text.trim();
  // Recent places only while the field is empty and in use, so the form stays short.
  const options =
    suggestions.length > 0 ? suggestions : focused && !query && !selected ? recent.slice(0, 4) : [];
  const failed = searchError !== null || (searched && suggestions.length === 0);
  const error =
    selected || !query
      ? null
      : (searchError ??
        (query.length < 3
          ? 'Type at least 3 letters'
          : searched && suggestions.length === 0
            ? 'No matching place. Try an area, road or landmark nearby.'
            : searched
              ? 'Choose an address from the list'
              : null));

  return (
    <div className="space-y-2">
      <label htmlFor={id} className="block font-semibold">
        {label}
      </label>
      <div className="relative">
        <input
          id={id}
          aria-invalid={!!error}
          aria-describedby={error ? `${id}-error` : undefined}
          placeholder="Search area, road or landmark"
          autoComplete="off"
          value={text}
          onFocus={() => setFocused(true)}
          onBlur={() => setFocused(false)}
          onChange={(e) => type(e.target.value)}
          className={`${inputClass} pr-11`}
        />
        <span className="absolute inset-y-0 right-3 flex items-center">
          {searching ? (
            <LoaderCircle aria-label="Searching" size={18} className="animate-spin text-fg-3" />
          ) : selected ? (
            <CircleCheck aria-label="Address found" size={18} className="text-route" />
          ) : null}
        </span>
      </div>
      {error && (
        <p id={`${id}-error`} className={`text-xs ${failed ? 'text-bad' : 'text-fg-3'}`}>
          {error}
        </p>
      )}
      {options.length > 0 && (
        // Keep focus in the field while a place is being pressed.
        <div onMouseDown={(e) => e.preventDefault()}>
          <ul
            aria-label={
              suggestions.length > 0 ? `${label} suggestions` : `Recent places for ${label}`
            }
            className="divide-y divide-line overflow-hidden rounded-md border border-line bg-surface"
          >
            {options.map((p) => {
              const { name, area } = splitPlace(p);
              return (
                <li key={`${p.address}-${p.lat}-${p.lng}`}>
                  <button
                    type="button"
                    className="flex min-h-12 w-full items-center gap-3 px-3 py-2 text-left hover:bg-sunken"
                    onClick={() => pick(p)}
                  >
                    {suggestions.length > 0 ? (
                      <MapPin aria-hidden size={16} className="shrink-0 text-route" />
                    ) : (
                      <History aria-hidden size={16} className="shrink-0 text-fg-3" />
                    )}
                    <span className="min-w-0">
                      <span className="block truncate font-semibold">{name}</span>
                      <span className="block truncate text-xs text-fg-3">{area}</span>
                    </span>
                  </button>
                </li>
              );
            })}
          </ul>
          {suggestions.length > 0 && (
            // Required by Geoapify's free plan.
            <p className="mt-1.5 text-xs text-fg-3">
              Powered by{' '}
              <a
                href="https://www.geoapify.com/"
                target="_blank"
                rel="noopener"
                className="underline"
              >
                Geoapify
              </a>
              , ©{' '}
              <a
                href="https://www.openstreetmap.org/copyright"
                target="_blank"
                rel="noopener"
                className="underline"
              >
                OpenStreetMap
              </a>{' '}
              contributors
            </p>
          )}
        </div>
      )}
    </div>
  );
}
