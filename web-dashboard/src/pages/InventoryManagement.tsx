import { useEffect, useState } from 'react';
import axiosClient from '../api/axiosClient';
import { Product } from '../types';

export default function InventoryManagement() {
  const [products, setProducts] = useState<Product[]>([]);
  const [batchModalProduct, setBatchModalProduct] = useState<Product | null>(null);
  const [batchNumber, setBatchNumber] = useState('');
  const [quantity, setQuantity] = useState('100');

  const loadProducts = async () => {
    const res = await axiosClient.get('/products');
    setProducts(res.data.data ?? []);
  };

  useEffect(() => {
    loadProducts().catch(() => {});
  }, []);

  const handleAddBatch = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!batchModalProduct) return;
    await axiosClient.post(`/products/${batchModalProduct.id}/batches`, {
      batch_number: batchNumber,
      quantity: Number(quantity),
    });
    setBatchModalProduct(null);
    setBatchNumber('');
    await loadProducts();
  };

  return (
    <div>
      <div className="page-header">
        <h2>Inventory & Batch Tracking</h2>
        <button className="btn" onClick={() => loadProducts()}>
          Refresh Stock
        </button>
      </div>

      <div className="card">
        <table>
          <thead>
            <tr>
              <th>SKU</th>
              <th>Product Name</th>
              <th>Category</th>
              <th>Unit Price</th>
              <th>Total Stock</th>
              <th>Reorder Level</th>
              <th>Action</th>
            </tr>
          </thead>
          <tbody>
            {products.map((p) => {
              const isLow = p.total_stock <= p.reorder_level;
              return (
                <tr key={p.id}>
                  <td><code>{p.sku}</code></td>
                  <td>{p.name}</td>
                  <td>{p.category ?? '-'}</td>
                  <td>LKR {Number(p.unit_price).toLocaleString()}</td>
                  <td>
                    <span className={`badge ${isLow ? 'badge-danger' : 'badge-success'}`}>
                      {p.total_stock} {p.unit}
                    </span>
                  </td>
                  <td>{p.reorder_level}</td>
                  <td>
                    <button
                      className="btn btn-primary"
                      onClick={() => {
                        setBatchModalProduct(p);
                        setBatchNumber(`BCH-${Date.now().toString().slice(-5)}`);
                      }}
                    >
                      + Allocate Batch
                    </button>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>

      {batchModalProduct && (
        <div className="card" style={{ marginTop: 18, maxWidth: 420 }}>
          <h3 style={{ marginTop: 0 }}>Allocate Stock: {batchModalProduct.name}</h3>
          <form onSubmit={handleAddBatch} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
            <input
              required
              placeholder="Batch Number"
              value={batchNumber}
              onChange={(e) => setBatchNumber(e.target.value)}
            />
            <input
              required
              type="number"
              min="1"
              placeholder="Quantity"
              value={quantity}
              onChange={(e) => setQuantity(e.target.value)}
            />
            <div style={{ display: 'flex', gap: 8 }}>
              <button className="btn btn-primary" type="submit">Save Batch</button>
              <button className="btn" type="button" onClick={() => setBatchModalProduct(null)}>Cancel</button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
}
