import { Bar, BarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import { SalesForecast } from '../../types';

interface Props {
  forecasts: SalesForecast[];
}

export default function DemandForecastChart({ forecasts }: Props) {
  const chartData = forecasts.map((f) => ({
    name: f.product?.sku ?? `SKU-${f.product_id}`,
    predicted: f.predicted_quantity,
    stock: f.current_stock,
    reorder: f.recommended_reorder,
  }));

  return (
    <div className="card" style={{ height: 340 }}>
      <h3 style={{ marginTop: 0, fontSize: 16 }}>Next Month Predicted Demand vs Current Stock</h3>
      <ResponsiveContainer width="100%" height={270}>
        <BarChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="name" />
          <YAxis />
          <Tooltip />
          <Legend />
          <Bar dataKey="predicted" name="AI Predicted Qty" fill="#0f766e" radius={[4, 4, 0, 0]} />
          <Bar dataKey="stock" name="Current Stock" fill="#3b82f6" radius={[4, 4, 0, 0]} />
          <Bar dataKey="reorder" name="Recommended Reorder" fill="#f59e0b" radius={[4, 4, 0, 0]} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  );
}
