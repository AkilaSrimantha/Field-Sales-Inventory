import { useEffect, useState } from 'react';
import axiosClient from '../api/axiosClient';
import { Order } from '../types';

export default function OrdersListPage() {
  const [orders, setOrders] = useState<Order[]>([]);
  const [filter, setFilter] = useState<string>('');

  const loadOrders = async (syncStatus?: string) => {
    const res = await axiosClient.get('/orders', {
      params: syncStatus ? { sync_status: syncStatus } : {},
    });
    setOrders(res.data.data ?? []);
  };

  useEffect(() => {
    loadOrders().catch(() => {});
  }, []);

  const resolveConflict = async (orderId: number, resolution: 'accept_partial' | 'cancel') => {
    await axiosClient.post(`/orders/${orderId}/resolve-conflict`, { resolution });
    await loadOrders(filter || undefined);
  };

  return (
    <div>
      <div className="page-header">
        <h2>Orders & Sync Conflict Resolution</h2>
        <select
          value={filter}
          onChange={(e) => {
            setFilter(e.target.value);
            loadOrders(e.target.value || undefined).catch(() => {});
          }}
        >
          <option value="">All Sync States</option>
          <option value="synced">Synced</option>
          <option value="conflict">Conflicts Only</option>
        </select>
      </div>

      <div className="card">
        <table>
          <thead>
            <tr>
              <th>Order #</th>
              <th>Client UUID</th>
              <th>Outlet</th>
              <th>Rep</th>
              <th>Total</th>
              <th>Sync Status</th>
              <th>Conflict / Resolution</th>
            </tr>
          </thead>
          <tbody>
            {orders.map((order) => (
              <tr key={order.client_uuid}>
                <td>{order.order_number}</td>
                <td><code>{order.client_uuid.slice(0, 8)}...</code></td>
                <td>{order.outlet?.name ?? '-'}</td>
                <td>{order.user?.name ?? '-'}</td>
                <td>LKR {Number(order.total_amount).toLocaleString()}</td>
                <td>
                  <span className={`badge ${order.sync_status === 'conflict' ? 'badge-danger' : 'badge-success'}`}>
                    {order.sync_status}
                  </span>
                </td>
                <td>
                  {order.sync_status === 'conflict' ? (
                    <div>
                      <div style={{ fontSize: 12, color: '#991b1b', marginBottom: 6 }}>{order.conflict_reason}</div>
                      <div style={{ display: 'flex', gap: 6 }}>
                        <button
                          className="btn btn-primary"
                          onClick={() => resolveConflict(order.id, 'accept_partial')}
                        >
                          Fulfill Available
                        </button>
                        <button
                          className="btn btn-danger"
                          onClick={() => resolveConflict(order.id, 'cancel')}
                        >
                          Cancel
                        </button>
                      </div>
                    </div>
                  ) : (
                    <span style={{ color: '#64748b', fontSize: 12 }}>OK ({order.status})</span>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
