import { useEffect, useState } from 'react';
import axiosClient from '../api/axiosClient';
import { Order, Product, SalesForecast } from '../types';

export default function DashboardOverview() {
  const [orders, setOrders] = useState<Order[]>([]);
  const [products, setProducts] = useState<Product[]>([]);
  const [forecasts, setForecasts] = useState<SalesForecast[]>([]);

  useEffect(() => {
    Promise.allSettled([
      axiosClient.get('/orders'),
      axiosClient.get('/products'),
      axiosClient.get('/forecasts'),
    ]).then(([ordersRes, productsRes, forecastsRes]) => {
      if (ordersRes.status === 'fulfilled') setOrders(ordersRes.value.data.data ?? []);
      if (productsRes.status === 'fulfilled') setProducts(productsRes.value.data.data ?? []);
      if (forecastsRes.status === 'fulfilled') setForecasts(forecastsRes.value.data.data ?? []);
    });
  }, []);

  const totalSales = orders.reduce((sum, o) => sum + Number(o.total_amount), 0);
  const conflictCount = orders.filter((o) => o.sync_status === 'conflict').length;
  const lowStockCount = products.filter((p) => p.total_stock <= p.reorder_level).length;

  return (
    <div>
      <div className="page-header">
        <h2>Head Office Overview</h2>
        <span className="badge badge-info">Real-Time Delta Sync Monitor</span>
      </div>

      <div className="grid-4">
        <div className="card">
          <div className="stat-label">Total Order Revenue</div>
          <div className="stat-value">LKR {totalSales.toLocaleString()}</div>
        </div>
        <div className="card">
          <div className="stat-label">Synced Orders</div>
          <div className="stat-value">{orders.length}</div>
        </div>
        <div className="card">
          <div className="stat-label">Stock Conflicts</div>
          <div className="stat-value" style={{ color: conflictCount > 0 ? '#dc2626' : '#16a34a' }}>
            {conflictCount}
          </div>
        </div>
        <div className="card">
          <div className="stat-label">Low Stock Alerts</div>
          <div className="stat-value" style={{ color: lowStockCount > 0 ? '#d97706' : '#16a34a' }}>
            {lowStockCount}
          </div>
        </div>
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
        <div className="card">
          <h3 style={{ marginTop: 0 }}>Recent Field Orders</h3>
          <table>
            <thead>
              <tr>
                <th>Order #</th>
                <th>Outlet</th>
                <th>Rep</th>
                <th>Sync</th>
              </tr>
            </thead>
            <tbody>
              {orders.slice(0, 6).map((o) => (
                <tr key={o.client_uuid}>
                  <td>{o.order_number}</td>
                  <td>{o.outlet?.name ?? '-'}</td>
                  <td>{o.user?.name ?? '-'}</td>
                  <td>
                    <span className={`badge ${o.sync_status === 'conflict' ? 'badge-danger' : 'badge-success'}`}>
                      {o.sync_status}
                    </span>
                  </td>
                </tr>
              ))}
              {orders.length === 0 && (
                <tr>
                  <td colSpan={4} style={{ color: '#64748b' }}>
                    Connect to Laravel API to view synced orders.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>

        <div className="card">
          <h3 style={{ marginTop: 0 }}>Top AI Forecast Picks</h3>
          <table>
            <thead>
              <tr>
                <th>Product</th>
                <th>Predicted Qty</th>
                <th>Reorder</th>
              </tr>
            </thead>
            <tbody>
              {forecasts.slice(0, 5).map((f) => (
                <tr key={f.id}>
                  <td>{f.product?.name ?? `Product #${f.product_id}`}</td>
                  <td>{f.predicted_quantity}</td>
                  <td>
                    <span className={`badge ${f.recommended_reorder > 0 ? 'badge-warn' : 'badge-success'}`}>
                      {f.recommended_reorder > 0 ? `+${f.recommended_reorder}` : 'Healthy'}
                    </span>
                  </td>
                </tr>
              ))}
              {forecasts.length === 0 && (
                <tr>
                  <td colSpan={3} style={{ color: '#64748b' }}>
                    No AI forecast generated yet.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
