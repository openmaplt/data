import { setWorkerUrl } from 'maplibre-gl';

// maplibre-gl v6 no longer auto-configures its worker under a bundler. The
// files are served unhashed from /public (scripts/copy-maplibre-worker.mjs):
// Turbopack would hash them and break the worker's import of its sibling.
if (typeof window !== 'undefined') {
  setWorkerUrl(
    new URL(
      '/maplibre/maplibre-gl-worker.mjs',
      window.location.origin,
    ).toString(),
  );
}
