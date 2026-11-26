import { useEffect, useState } from 'react';
import axiosClient from '../api/axiosClient';
import DemandForecastChart from '../components/charts/DemandForecastChart';
import { SalesForecast } from '../types';

export default function AiForecastingPage() {
  const [forecasts, setForecasts] = useState<SalesForecast[]>([]);
  const [month, setMonth] = useState<string>('');
  const [generating, setGenerating] = useState(false);

  const loadForecasts = async () => {
    const res = await axiosClient.get('/forecasts');
    setMonth(res.data.forecast_month ?? '');
    setForecasts(res.data.data ?? []);
  };

  useEffect(() => {
    loadForecasts().catch(() => {});
  }, []);

  const handleGenerate = async () => {
    setGenerating(true);
    try {
      const res = await axiosClient.post('/forecasts/generate');
      setForecasts(res.data.data ?? []);
    } finally {
      setGenerating(false);
    }
  };

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>AI Demand Forecasting {month ? `(${month})` : ''}</h2>
          <span style={{ fontSize: 13, color: '#64748b' }}>
            Powered by 6-month sales velocity JSON & Gemini structured predictions
          </span>
        </div>
        <button className="btn btn-primary" onClick={handleGenerate} disabled={generating}>
          {generating ? 'Running Gemini Forecast...' : 'Regenerate AI Forecast'}
        </button>
      </div>

      <DemandForecastChart forecasts={forecasts} />

      <div className="card" style={{ marginTop: 18 }}>
        <h3 style={{ marginTop: 0 }}>Next Month Top-Selling Items & Reorder Plan</h3>
        <table>
          <thead>
            <tr>
              <th>SKU</th>
              <th>Product</th>
              <th>Predicted Demand</th>
              <th>Current Stock</th>
              <th>Recommended Reorder</th>
              <th>Trend</th>
              <th>AI Reasoning</th>
            </tr>
          </thead>
          <tbody>
            {forecasts.map((f) => (
              <tr key={f.id}>
                <td><code>{f.product?.sku ?? '-'}</code></td>
                <td>{f.product?.name ?? `Product #${f.product_id}`}</td>
                <td><strong>{f.predicted_quantity}</strong></td>
                <td>{f.current_stock}</td>
                <td>
                  <span className={`badge ${f.recommended_reorder > 0 ? 'badge-warn' : 'badge-success'}`}>
                    {f.recommended_reorder > 0 ? `Order ${f.recommended_reorder}` : 'Sufficient'}
                  </span>
                </td>
                <td>
                  <span className="badge badge-info">{f.trend}</span>
                </td>
                <td style={{ fontSize: 12, color: '#475569' }}>{f.reasoning}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
