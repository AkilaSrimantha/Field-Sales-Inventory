import { useEffect, useRef, useState } from 'react';
import { GpsLog } from '../../types';

interface Props {
  logs: GpsLog[];
}

declare global {
  interface Window {
    google?: {
      maps: {
        Map: new (el: HTMLElement, opts: Record<string, unknown>) => unknown;
        Polyline: new (opts: Record<string, unknown>) => { setMap: (m: unknown) => void };
        Marker: new (opts: Record<string, unknown>) => unknown;
      };
    };
  }
}

export default function LiveRepTrackerMap({ logs }: Props) {
  const mapRef = useRef<HTMLDivElement | null>(null);
  const apiKey = import.meta.env.VITE_GOOGLE_MAPS_API_KEY;
  const [mapsReady, setMapsReady] = useState(false);

  useEffect(() => {
    if (!apiKey) return;
    if (window.google?.maps) {
      setMapsReady(true);
      return;
    }

    const script = document.createElement('script');
    script.src = `https://maps.googleapis.com/maps/api/js?key=${apiKey}`;
    script.async = true;
    script.onload = () => setMapsReady(true);
    document.head.appendChild(script);
  }, [apiKey]);

  useEffect(() => {
    if (!mapsReady || !mapRef.current || !window.google?.maps || logs.length === 0) return;

    const center = { lat: Number(logs[0].latitude), lng: Number(logs[0].longitude) };
    const map = new window.google.maps.Map(mapRef.current, {
      center,
      zoom: 9,
      mapTypeControl: false,
    });

    const path = logs.map((l) => ({ lat: Number(l.latitude), lng: Number(l.longitude) }));
    const polyline = new window.google.maps.Polyline({
      path,
      geodesic: true,
      strokeColor: '#0f766e',
      strokeOpacity: 0.9,
      strokeWeight: 4,
    });
    polyline.setMap(map);

    logs.forEach((log) => {
      new window.google!.maps.Marker({
        position: { lat: Number(log.latitude), lng: Number(log.longitude) },
        map,
        title: `${log.user?.name ?? 'Rep'} (${log.event_type})`,
      });
    });
  }, [mapsReady, logs]);

  if (!apiKey) {
    // Interactive coordinate preview when Google Maps key is not yet configured
    const lats = logs.map((l) => Number(l.latitude));
    const lngs = logs.map((l) => Number(l.longitude));
    const minLat = Math.min(...lats, 7.2);
    const maxLat = Math.max(...lats, 8.4);
    const minLng = Math.min(...lngs, 80.3);
    const maxLng = Math.max(...lngs, 80.7);

    const project = (lat: number, lng: number) => {
      const x = 40 + ((lng - minLng) / Math.max(0.01, maxLng - minLng)) * 520;
      const y = 260 - ((lat - minLat) / Math.max(0.01, maxLat - minLat)) * 220;
      return { x, y };
    };

    const points = logs.map((l) => project(Number(l.latitude), Number(l.longitude)));
    const polylinePoints = points.map((p) => `${p.x},${p.y}`).join(' ');

    return (
      <div className="card">
        <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
          <strong>Route Telemetry Preview</strong>
          <span style={{ fontSize: 12, color: '#64748b' }}>
            Set <code>VITE_GOOGLE_MAPS_API_KEY</code> in <code>.env</code> for live Google Maps tiles
          </span>
        </div>
        <svg viewBox="0 0 600 300" style={{ width: '100%', height: 320, background: '#f1f5f9', borderRadius: 10 }}>
          {points.length > 1 && (
            <polyline
              fill="none"
              stroke="#0f766e"
              strokeWidth="3"
              strokeDasharray="6 4"
              points={polylinePoints}
            />
          )}
          {logs.map((log, i) => {
            const { x, y } = points[i];
            const fill = log.event_type === 'order_placed' ? '#16a34a' : log.event_type === 'check_in' ? '#d97706' : '#0284c7';
            return (
              <g key={log.client_uuid}>
                <circle cx={x} cy={y} r={7} fill={fill} stroke="#ffffff" strokeWidth={2} />
                <text x={x + 10} y={y + 4} fontSize="11" fill="#0f172a">
                  {log.outlet?.name ?? log.event_type}
                </text>
              </g>
            );
          })}
        </svg>
      </div>
    );
  }

  return <div ref={mapRef} style={{ width: '100%', height: 420, borderRadius: 12, border: '1px solid #e2e8f0' }} />;
}
