import { useEffect, useState } from 'react';
import axiosClient from '../api/axiosClient';
import LiveRepTrackerMap from '../components/maps/LiveRepTrackerMap';
import { GpsLog } from '../types';

export default function LiveTrackingPage() {
  const [logs, setLogs] = useState<GpsLog[]>([]);
  const [selectedRep, setSelectedRep] = useState<string>('');

  const fetchLogs = async (userId?: string) => {
    const res = await axiosClient.get('/route-logs', {
      params: userId ? { user_id: userId } : {},
    });
    setLogs(res.data.data ?? []);
  };

  useEffect(() => {
    fetchLogs().catch(() => {});
  }, []);

  return (
    <div>
      <div className="page-header">
        <h2>Live Rep Route Tracking</h2>
        <div style={{ display: 'flex', gap: 10 }}>
          <select
            value={selectedRep}
            onChange={(e) => {
              setSelectedRep(e.target.value);
              fetchLogs(e.target.value || undefined).catch(() => {});
            }}
          >
            <option value="">All Field Reps</option>
            <option value="2">Kasun Perera (Central)</option>
            <option value="3">Nimal Jayawardena (NCP)</option>
          </select>
          <button className="btn btn-primary" onClick={() => fetchLogs(selectedRep || undefined)}>
            Refresh GPS Logs
          </button>
        </div>
      </div>

      <LiveRepTrackerMap logs={logs} />

      <div className="card" style={{ marginTop: 18 }}>
        <h3 style={{ marginTop: 0 }}>Route Check-ins & Breadcrumbs</h3>
        <table>
          <thead>
            <tr>
              <th>Time</th>
              <th>Rep</th>
              <th>Event</th>
              <th>Outlet</th>
              <th>Coordinates</th>
              <th>Battery</th>
            </tr>
          </thead>
          <tbody>
            {logs.map((log) => (
              <tr key={log.client_uuid}>
                <td>{new Date(log.recorded_at).toLocaleString()}</td>
                <td>{log.user?.name ?? `User #${log.user_id}`}</td>
                <td>
                  <span className="badge badge-info">{log.event_type}</span>
                </td>
                <td>{log.outlet?.name ?? 'In Transit'}</td>
                <td>
                  {Number(log.latitude).toFixed(4)}, {Number(log.longitude).toFixed(4)}
                </td>
                <td>{log.battery_level != null ? `${log.battery_level}%` : '-'}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
