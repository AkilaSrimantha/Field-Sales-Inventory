import { NavLink } from 'react-router-dom';
import { BarChart3, Box, LayoutDashboard, MapPin, ShoppingCart } from 'lucide-react';

const navItems = [
  { to: '/', label: 'Dashboard Overview', icon: LayoutDashboard },
  { to: '/live-tracking', label: 'Live GPS Tracking', icon: MapPin },
  { to: '/inventory', label: 'Inventory & Batches', icon: Box },
  { to: '/orders', label: 'Orders & Conflicts', icon: ShoppingCart },
  { to: '/ai-forecasting', label: 'AI Sales Forecast', icon: BarChart3 },
];

export default function Sidebar() {
  return (
    <aside className="sidebar">
      <div className="brand">
        <h1>Field Sales HQ</h1>
        <p>Offline-First Distribution</p>
      </div>
      <nav style={{ display: 'flex', flexDirection: 'column', gap: '4px' }}>
        {navItems.map(({ to, label, icon: Icon }) => (
          <NavLink
            key={to}
            to={to}
            end={to === '/'}
            className={({ isActive }) => `nav-link${isActive ? ' active' : ''}`}
          >
            <Icon size={17} />
            <span>{label}</span>
          </NavLink>
        ))}
      </nav>
    </aside>
  );
}
