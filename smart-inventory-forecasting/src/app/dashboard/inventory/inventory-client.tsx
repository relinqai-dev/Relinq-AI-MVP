'use client';

import { useState, useEffect, useCallback } from 'react';
import { AppHeader } from '@/components/layout/AppHeader';
import { AppSidebar } from '@/components/layout/AppSidebar';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { Search, RefreshCw } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { useRouter } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';

// Stock thresholds
const LOW_STOCK_THRESHOLD = 20;
const OUT_OF_STOCK_THRESHOLD = 0;

interface InventoryItem {
  id: string;
  name: string;
  sku: string;
  vendor: string;
  vendorId: string | null;
  currentStock: number;
  forecastedSales: number;
  stockStatus: 'in-stock' | 'low-stock' | 'out-of-stock';
}

interface Supplier {
  id: string;
  name: string;
}

export default function InventoryPageClient() {
  const router = useRouter();
  const [searchQuery, setSearchQuery] = useState('');
  const [vendorFilter, setVendorFilter] = useState('all');
  const [stockFilter, setStockFilter] = useState('all');
  const [inventory, setInventory] = useState<InventoryItem[]>([]);
  const [suppliers, setSuppliers] = useState<Supplier[]>([]);
  const [loading, setLoading] = useState(true);

  const fetchInventory = useCallback(async () => {
    setLoading(true);
    try {
      const supabase = createClient();
      
      // Fetch inventory items with supplier names
      const { data: items, error: itemsError } = await supabase
        .from('inventory_items')
        .select(`
          id,
          sku,
          name,
          current_stock,
          supplier_id,
          suppliers (
            id,
            name
          )
        `)
        .order('name');

      if (itemsError) {
        console.error('Error fetching inventory:', itemsError);
        return;
      }

      // Fetch suppliers for filter dropdown
      const { data: suppliersData, error: suppliersError } = await supabase
        .from('suppliers')
        .select('id, name')
        .order('name');

      if (suppliersError) {
        console.error('Error fetching suppliers:', suppliersError);
      } else {
        setSuppliers(suppliersData || []);
      }

      // Fetch forecasts for each item
      const { data: forecasts } = await supabase
        .from('forecasts')
        .select('sku, forecast_quantity')
        .order('created_at', { ascending: false });

      // Create a map of latest forecasts by SKU
      const forecastMap = new Map<string, number>();
      forecasts?.forEach(f => {
        if (!forecastMap.has(f.sku)) {
          forecastMap.set(f.sku, f.forecast_quantity);
        }
      });

      // Transform data - Supabase returns suppliers as array from join
      const transformedItems: InventoryItem[] = (items || []).map((item) => {
        // Handle suppliers - can be array or single object depending on query
        const supplierData = Array.isArray(item.suppliers) 
          ? item.suppliers[0] 
          : item.suppliers;
        const currentStock = item.current_stock || 0;
        let stockStatus: 'in-stock' | 'low-stock' | 'out-of-stock' = 'in-stock';
        
        if (currentStock <= OUT_OF_STOCK_THRESHOLD) {
          stockStatus = 'out-of-stock';
        } else if (currentStock < LOW_STOCK_THRESHOLD) {
          stockStatus = 'low-stock';
        }

        return {
          id: item.id,
          name: item.name,
          sku: item.sku,
          vendor: supplierData?.name || 'Unassigned',
          vendorId: item.supplier_id,
          currentStock,
          forecastedSales: forecastMap.get(item.sku) || 0,
          stockStatus,
        };
      });

      setInventory(transformedItems);
    } catch (error) {
      console.error('Error loading inventory:', error);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchInventory();
  }, [fetchInventory]);

  const filteredInventory = inventory.filter((item) => {
    const matchesSearch = item.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
                         item.sku.toLowerCase().includes(searchQuery.toLowerCase());
    const matchesVendor = vendorFilter === 'all' || item.vendorId === vendorFilter || 
                         (vendorFilter === 'unassigned' && !item.vendorId);
    const matchesStock = stockFilter === 'all' || item.stockStatus === stockFilter;
    
    return matchesSearch && matchesVendor && matchesStock;
  });

  const getStockBadge = (status: string) => {
    switch (status) {
      case 'in-stock':
        return <Badge className="bg-emerald-100 text-emerald-800 font-semibold border border-emerald-200">In Stock</Badge>;
      case 'low-stock':
        return <Badge className="bg-amber-100 text-amber-800 font-semibold border border-amber-200">Low Stock</Badge>;
      case 'out-of-stock':
        return <Badge className="bg-red-100 text-red-800 font-semibold border border-red-200">Out of Stock</Badge>;
      default:
        return null;
    }
  };

  return (
    <div className="min-h-screen bg-slate-50">
      <AppHeader />
      <AppSidebar />
      
      <main className="ml-64 pt-16">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <div className="space-y-6">
            {/* Header */}
            <div className="space-y-1">
              <h1 className="text-4xl font-bold text-gray-900 tracking-tight">Master Catalog</h1>
              <p className="text-lg text-gray-600 font-medium">Your single source of truth for all products</p>
            </div>

            {/* Filters */}
            <Card className="p-6">
              <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
                {/* Search */}
                <div className="relative">
                  <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 text-slate-400 w-4 h-4" />
                  <Input
                    placeholder="Search products or SKU..."
                    value={searchQuery}
                    onChange={(e) => setSearchQuery(e.target.value)}
                    className="pl-10"
                  />
                </div>

                {/* Vendor Filter */}
                <Select value={vendorFilter} onValueChange={setVendorFilter}>
                  <SelectTrigger>
                    <SelectValue placeholder="All Vendors" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="all">All Vendors</SelectItem>
                    <SelectItem value="unassigned">Unassigned</SelectItem>
                    {suppliers.map((supplier) => (
                      <SelectItem key={supplier.id} value={supplier.id}>
                        {supplier.name}
                      </SelectItem>
                    ))}
                  </SelectContent>
                </Select>

                {/* Stock Status Filter */}
                <Select value={stockFilter} onValueChange={setStockFilter}>
                  <SelectTrigger>
                    <SelectValue placeholder="All Stock Status" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="all">All Stock Status</SelectItem>
                    <SelectItem value="in-stock">In Stock</SelectItem>
                    <SelectItem value="low-stock">Low Stock</SelectItem>
                    <SelectItem value="out-of-stock">Out of Stock</SelectItem>
                  </SelectContent>
                </Select>

                {/* Refresh Button */}
                <Button 
                  variant="outline" 
                  onClick={fetchInventory}
                  disabled={loading}
                >
                  <RefreshCw className={`w-4 h-4 mr-2 ${loading ? 'animate-spin' : ''}`} />
                  Refresh
                </Button>
              </div>
            </Card>

            {/* Inventory Table */}
            <Card className="p-6">
              <div className="overflow-x-auto">
                <Table>
                  <TableHeader>
                    <TableRow>
                        <TableHead>Product Name</TableHead>
                        <TableHead>SKU</TableHead>
                        <TableHead>Assigned Vendor</TableHead>
                        <TableHead className="text-right">Current Stock</TableHead>
                        <TableHead className="text-right">7-Day Forecast</TableHead>
                        <TableHead>Status</TableHead>
                        <TableHead>Action</TableHead>
                      </TableRow>
                  </TableHeader>
                  <TableBody>
                    {loading ? (
                      <TableRow>
                        <TableCell colSpan={8} className="text-center py-8">
                          Loading inventory...
                        </TableCell>
                      </TableRow>
                    ) : filteredInventory.length === 0 ? (
                      <TableRow>
                        <TableCell colSpan={7} className="text-center py-8 text-slate-500">
                          {inventory.length === 0 
                            ? 'No inventory items yet. Import data or add items to get started.'
                            : 'No items found matching your filters.'}
                        </TableCell>
                      </TableRow>
                    ) : (
                      filteredInventory.map((item) => (
                        <TableRow key={item.id} className="cursor-pointer hover:bg-gray-50 transition-colors">
                          <TableCell className="font-semibold text-gray-900">{item.name}</TableCell>
                          <TableCell className="text-gray-700 font-medium">{item.sku}</TableCell>
                          <TableCell className="text-gray-700">{item.vendor}</TableCell>
                          <TableCell className="text-right font-semibold text-gray-900">{item.currentStock}</TableCell>
                          <TableCell className="text-right font-semibold text-gray-900">{item.forecastedSales || '-'}</TableCell>
                          <TableCell>{getStockBadge(item.stockStatus)}</TableCell>
                          <TableCell>
                            <Button
                              size="sm"
                              className="bg-gray-900 hover:bg-gray-800 text-white font-medium"
                              onClick={() => router.push(`/dashboard/inventory/${item.id}`)}
                            >
                              View Details
                            </Button>
                          </TableCell>
                        </TableRow>
                      ))
                    )}
                  </TableBody>
                </Table>
              </div>
            </Card>
          </div>
        </div>
      </main>
    </div>
  );
}
