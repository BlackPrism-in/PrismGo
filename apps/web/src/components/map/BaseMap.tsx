import 'leaflet/dist/leaflet.css';
import L, { type LatLngExpression } from 'leaflet';
import { Moon, Sun } from 'lucide-react';
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { MapContainer, Marker, TileLayer, useMap } from 'react-leaflet';
import { setPreferences, useMapIsDark } from '../../lib/preferences';

// Siliguri, where the client's fleet runs; maps with markers fit to them instead.
const SILIGURI: LatLngExpression = [26.7187, 88.425];

/**
 * Map canvas. Uses OpenStreetMap tiles until the Google Maps key is configured;
 * the markers and overlays on top don't change when the tiles do.
 */
export function BaseMap({
  children,
  className = '',
}: {
  children?: ReactNode;
  className?: string;
}) {
  return (
    <MapContainer center={SILIGURI} zoom={12} scrollWheelZoom className={`z-0 ${className}`}>
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
        url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
      />
      {children}
      <MapLight />
    </MapContainer>
  );
}

/** Switches every map between day and night colours, whatever the app looks like. */
function MapLight() {
  const dark = useMapIsDark();
  const label = dark ? 'Use the light map' : 'Use the dark map';
  return (
    <button
      type="button"
      aria-label={label}
      title={label}
      onClick={() => setPreferences({ map: dark ? 'light' : 'dark' })}
      className="absolute top-2.5 right-2.5 z-[1000] flex h-10 w-10 items-center justify-center rounded-full border border-line-strong bg-surface text-fg transition-[scale] duration-200 ease-(--settle) hover:scale-110 active:scale-90"
    >
      {dark ? <Sun aria-hidden size={18} /> : <Moon aria-hidden size={18} />}
    </button>
  );
}

/** Fits the view to the given points when `fitKey` changes (not on every live update). */
export function FitBounds({ points, fitKey }: { points: [number, number][]; fitKey: string }) {
  const map = useMap();
  useEffect(() => {
    if (points.length === 1) map.setView(points[0]!, 14);
    else if (points.length > 1)
      map.fitBounds(L.latLngBounds(points), { padding: [40, 40], maxZoom: 15 });
    // eslint-disable-next-line react-hooks/exhaustive-deps -- refit only when the key changes
  }, [fitKey, map]);
  return null;
}

/** Pans to a point when it changes (e.g. a vehicle picked from a list). */
export function FlyTo({ to }: { to: [number, number] | null }) {
  const map = useMap();
  useEffect(() => {
    if (to) map.flyTo(to, Math.max(map.getZoom(), 14), { duration: 0.6 });
  }, [to, map]);
  return null;
}

/** A vehicle that drives to its next GPS position instead of jumping there. */
export function GlidingMarker({
  position: [lat, lng],
  icon,
  children,
}: {
  position: [number, number];
  icon: L.DivIcon;
  children?: ReactNode;
}) {
  const ref = useRef<L.Marker>(null);
  // Leaflet owns the position after the first draw, so React must not reset it.
  const [first] = useState<[number, number]>([lat, lng]);
  useEffect(() => {
    const marker = ref.current;
    if (!marker) return;
    const from = marker.getLatLng();
    const still = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    // A long way at once is a gap in the signal, not a drive.
    if (still || from.distanceTo([lat, lng]) > 3000) {
      marker.setLatLng([lat, lng]);
      return;
    }
    const began = performance.now();
    let frame = requestAnimationFrame(function step(now) {
      const t = Math.min(1, Math.max(0, (now - began) / 1600));
      const e = t * t * (3 - 2 * t);
      marker.setLatLng([from.lat + (lat - from.lat) * e, from.lng + (lng - from.lng) * e]);
      if (t < 1) frame = requestAnimationFrame(step);
    });
    return () => cancelAnimationFrame(frame);
  }, [lat, lng]);
  return (
    <Marker ref={ref} position={first} icon={icon}>
      {children}
    </Marker>
  );
}
