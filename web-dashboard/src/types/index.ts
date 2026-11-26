export interface InventoryBatch {
  id: number;
  batch_number: string;
  quantity_initial: number;
  quantity_remaining: number;
  expiry_date: string | null;
}

export interface Product {
  id: number;
  sku: string;
  name: string;
  category: string | null;
  unit: string;
  unit_price: number;
  reorder_level: number;
  total_stock: number;
  batches?: InventoryBatch[];
}

export interface Order {
  id: number;
  client_uuid: string;
  order_number: string;
  subtotal: number;
  discount_amount: number;
  total_amount: number;
  status: 'confirmed' | 'on_hold' | 'dispatched' | 'cancelled';
  sync_status: 'pending' | 'synced' | 'conflict';
  conflict_reason: string | null;
  order_date: string;
  synced_at: string | null;
  user?: { id: number; name: string; territory: string | null };
  outlet?: { id: number; code: string; name: string; city: string | null; route_name: string | null };
  items?: Array<{
    id: number;
    quantity: number;
    unit_price: number;
    line_total: number;
    product?: { id: number; sku: string; name: string };
  }>;
}

export interface GpsLog {
  id: number;
  client_uuid: string;
  user_id: number;
  outlet_id: number | null;
  latitude: number;
  longitude: number;
  speed: number | null;
  battery_level: number | null;
  event_type: 'tracking' | 'check_in' | 'order_placed';
  recorded_at: string;
  user?: { id: number; name: string; territory: string | null };
  outlet?: { id: number; code: string; name: string; address: string };
}

export interface SalesForecast {
  id: number;
  product_id: number;
  forecast_month: string;
  predicted_quantity: number;
  current_stock: number;
  recommended_reorder: number;
  confidence_score: number;
  trend: 'rising' | 'stable' | 'declining';
  reasoning: string | null;
  product?: Product;
}
