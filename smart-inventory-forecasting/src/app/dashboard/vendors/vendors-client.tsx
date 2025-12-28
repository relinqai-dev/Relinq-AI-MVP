'use client';

import { useState, useEffect, useCallback } from 'react';
import { AppHeader } from '@/components/layout/AppHeader';
import { AppSidebar } from '@/components/layout/AppSidebar';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Plus, RefreshCw } from 'lucide-react';
import { useRouter } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';

interface Vendor {
  id: string;
  name: string;
  contactEmail: string;
  contactPhone: string;
  leadTime: number;
  productCount: number;
}

export default function VendorsPageClient() {
  const router = useRouter();
  const [vendors, setVendors] = useState<Vendor[]>([]);
  const [loading, setLoading] = useState(true);

  const fetchVendors = useCallback(async () => {
    setLoading(true);
    try {
      const supabase = createClient();
      
      // Fetch suppliers with product counts
      const { data: suppliersData, error: suppliersError } = await supabase
        .from('suppliers')
        .select('*')
        .order('name');

      if (suppliersError) {
        console.error('Error fetching suppliers:', suppliersError);
        return;
      }

      // Fetch inventory items to count products per supplier
      const { data: inventoryData } = await supabase
        .from('inventory_items')
        .select('supplier_id');

      // Count products per supplier
      const productCounts = new Map<string, number>();
      inventoryData?.forEach((item: { supplier_id: string | null }) => {
        if (item.supplier_id) {
          productCounts.set(
            item.supplier_id, 
            (productCounts.get(item.supplier_id) || 0) + 1
          );
        }
      });

      // Transform data
      const transformedVendors: Vendor[] = (suppliersData || []).map((supplier: {
        id: string;
        name: string;
        contact_email: string | null;
        contact_phone: string | null;
        lead_time_days: number | null;
      }) => ({
        id: supplier.id,
        name: supplier.name,
        contactEmail: supplier.contact_email || 'Not provided',
        contactPhone: supplier.contact_phone || 'Not provided',
        leadTime: supplier.lead_time_days || 7,
        productCount: productCounts.get(supplier.id) || 0,
      }));

      setVendors(transformedVendors);
    } catch (error) {
      console.error('Error loading vendors:', error);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchVendors();
  }, [fetchVendors]);

  return (
    <div className="min-h-screen bg-slate-50">
      <AppHeader />
      <AppSidebar />
      
      <main className="ml-64 pt-16">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          <div className="space-y-6">
            {/* Header */}
            <div className="flex items-center justify-between">
              <div>
                <h1 className="text-3xl font-bold text-slate-900">Vendor Management</h1>
                <p className="text-slate-600 mt-2">Manage your suppliers and vendors</p>
              </div>
              <div className="flex gap-2">
                <Button variant="outline" onClick={fetchVendors} disabled={loading}>
                  <RefreshCw className={`w-4 h-4 mr-2 ${loading ? 'animate-spin' : ''}`} />
                  Refresh
                </Button>
                <Button onClick={() => router.push('/dashboard/vendors/new')}>
                  <Plus className="w-4 h-4 mr-2" />
                  Add New Vendor
                </Button>
              </div>
            </div>

            {/* Vendor List */}
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
              {loading ? (
                <Card className="p-6">
                  <p className="text-slate-600">Loading vendors...</p>
                </Card>
              ) : vendors.length === 0 ? (
                <Card className="p-6 col-span-full text-center">
                  <p className="text-slate-500 mb-4">No vendors found. Add your first vendor to get started.</p>
                  <Button onClick={() => router.push('/dashboard/vendors/new')}>
                    <Plus className="w-4 h-4 mr-2" />
                    Add First Vendor
                  </Button>
                </Card>
              ) : (
                vendors.map((vendor) => (
                  <Card
                    key={vendor.id}
                    className="p-6 hover:shadow-lg transition-shadow cursor-pointer"
                    onClick={() => router.push(`/dashboard/vendors/${vendor.id}`)}
                  >
                    <h3 className="text-lg font-semibold text-slate-900 mb-4">{vendor.name}</h3>
                    <div className="space-y-2 text-sm">
                      <div>
                        <span className="text-slate-600">Email:</span>
                        <p className="text-slate-900">{vendor.contactEmail}</p>
                      </div>
                      <div>
                        <span className="text-slate-600">Phone:</span>
                        <p className="text-slate-900">{vendor.contactPhone}</p>
                      </div>
                      <div className="flex justify-between pt-4 border-t border-slate-200">
                        <div>
                          <span className="text-slate-600">Lead Time:</span>
                          <p className="text-slate-900 font-medium">{vendor.leadTime} days</p>
                        </div>
                        <div>
                          <span className="text-slate-600">Products:</span>
                          <p className="text-slate-900 font-medium">{vendor.productCount}</p>
                        </div>
                      </div>
                    </div>
                  </Card>
                ))
              )}
            </div>
          </div>
        </div>
      </main>
    </div>
  );
}
