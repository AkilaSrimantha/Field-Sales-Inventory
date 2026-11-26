import { BrowserRouter, Route, Routes } from 'react-router-dom';
import Sidebar from './components/layout/Sidebar';
import AiForecastingPage from './pages/AiForecastingPage';
import DashboardOverview from './pages/DashboardOverview';
import InventoryManagement from './pages/InventoryManagement';
import LiveTrackingPage from './pages/LiveTrackingPage';
import OrdersListPage from './pages/OrdersListPage';

export default function App() {
  return (
    <BrowserRouter>
      <div className="layout">
        <Sidebar />
        <main className="main-content">
          <Routes>
            <Route path="/" element={<DashboardOverview />} />
            <Route path="/live-tracking" element={<LiveTrackingPage />} />
            <Route path="/inventory" element={<InventoryManagement />} />
            <Route path="/orders" element={<OrdersListPage />} />
            <Route path="/ai-forecasting" element={<AiForecastingPage />} />
          </Routes>
        </main>
      </div>
    </BrowserRouter>
  );
}
