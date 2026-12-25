import { HttpException, HttpStatus, Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { RedisService } from '../redis/redis.service';
import type { PlaceDto } from './places.dto';

/** India's bounding box (minLon, minLat, maxLon, maxLat), for Photon. */
const INDIA_BBOX = '68.1,6.5,97.4,35.7';
const CACHE_TTL_S = 7 * 24 * 60 * 60;
const TIMEOUT_MS = 5000;

type Parts = Record<string, string | undefined>;

interface Found {
  country: string | undefined;
  parts: Parts;
  lat: number;
  lng: number;
}

/**
 * Address search for the request form, through the API so clients never call a third
 * party directly and never see its key. Uses Geoapify when GEOAPIFY_API_KEY is set; its
 * free plan requires the "Powered by Geoapify" link that both apps show under results.
 * Without a key (local development) it uses the public Photon server, which refuses
 * connections from Render.
 * PLACES_BIAS="lat,lng" ranks nearby places first (default: Siliguri).
 */
@Injectable()
export class PlacesService {
  private readonly logger = new Logger(PlacesService.name);

  constructor(
    private readonly config: ConfigService,
    private readonly redis: RedisService,
  ) {}

  async search(raw: string): Promise<PlaceDto[]> {
    const q = raw.trim().replace(/\s+/g, ' ');
    const apiKey = this.config.get<string>('GEOAPIFY_API_KEY')?.trim();
    const key = `places:${apiKey ? 'geoapify:' : ''}${q.toLowerCase()}`;
    const cached = await this.redis.get(key).catch(() => null);
    if (cached) return JSON.parse(cached) as PlaceDto[];

    const [lat, lng] = (this.config.get<string>('PLACES_BIAS') ?? '26.7271,88.3953').split(',');
    const near = { lat: lat!.trim(), lng: lng!.trim() };
    const url = apiKey ? geoapifyUrl(q, near, apiKey) : photonUrl(q, near);

    let found: Found[];
    try {
      const res = await fetch(url, {
        headers: { 'User-Agent': 'PrismGo/1.0 (vehicle requests)' },
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const body: unknown = await res.json();
      found = apiKey ? fromGeoapify(body) : fromPhoton(body);
    } catch (err) {
      // fetch() only says "fetch failed"; the real reason (refused, DNS, certificate) is in `cause`.
      const { message, cause } = err as Error & { cause?: { code?: string; message?: string } };
      const reason = cause ? ` (${cause.code ?? cause.message})` : '';
      // Only the host: the full URL holds the API key.
      this.logger.warn(`Place search failed at ${url.host}: ${message}${reason}`);
      throw new HttpException(
        'Address search is not available right now. Try again, or pick a recent place.',
        HttpStatus.FAILED_DEPENDENCY,
      );
    }

    const seen = new Set<string>();
    const places: PlaceDto[] = [];
    for (const f of found) {
      if (f.country?.toUpperCase() !== 'IN') continue;
      const address = label(f.parts);
      if (!address || seen.has(address)) continue;
      seen.add(address);
      places.push({ address, lat: round(f.lat), lng: round(f.lng) });
      if (places.length === 6) break;
    }
    await this.redis.set(key, JSON.stringify(places), 'EX', CACHE_TTL_S).catch(() => undefined);
    return places;
  }
}

type Near = { lat: string; lng: string };

function geoapifyUrl(q: string, near: Near, apiKey: string): URL {
  const url = new URL('https://api.geoapify.com/v1/geocode/autocomplete');
  url.search = new URLSearchParams({
    text: q,
    filter: 'countrycode:in',
    bias: `proximity:${near.lng},${near.lat}`,
    limit: '8',
    lang: 'en',
    format: 'json',
    apiKey,
  }).toString();
  return url;
}

function fromGeoapify(body: unknown): Found[] {
  const results = (body as { results?: Parts[] }).results ?? [];
  return results.map((r) => ({
    country: r['country_code'],
    parts: { ...r, district: r['suburb'] ?? r['district'] },
    lat: Number(r['lat']),
    lng: Number(r['lon']),
  }));
}

function photonUrl(q: string, near: Near): URL {
  const url = new URL('https://photon.komoot.io/api/');
  url.search = new URLSearchParams({
    q,
    lat: near.lat,
    lon: near.lng,
    bbox: INDIA_BBOX,
    limit: '8',
    lang: 'en',
  }).toString();
  return url;
}

function fromPhoton(body: unknown): Found[] {
  const { features = [] } = body as {
    features?: { geometry: { coordinates: [number, number] }; properties: Parts }[];
  };
  return features.map((f) => ({
    country: f.properties['countrycode'],
    parts: f.properties,
    lat: f.geometry.coordinates[1],
    lng: f.geometry.coordinates[0],
  }));
}

/** "City Centre, Sevoke Road, Siliguri, West Bengal" */
function label(p: Parts): string {
  const street =
    p['street'] && p['housenumber'] ? `${p['housenumber']} ${p['street']}` : p['street'];
  const parts = [p['name'], street, p['district'] ?? p['locality'], p['city'], p['state']];
  const out: string[] = [];
  for (const part of parts) {
    // Skip names with no Latin letters (OSM sometimes has only the Bengali name).
    if (part && /[A-Za-z]/.test(part) && !out.includes(part)) out.push(part);
  }
  return out.join(', ').slice(0, 300);
}

const round = (n: number) => Math.round(n * 1e6) / 1e6;
