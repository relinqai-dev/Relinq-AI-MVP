'use client';

import { useState, useEffect, useCallback } from 'react';
import { AppHeader } from '@/components/layout/AppHeader';
import { AppSidebar } from '@/components/layout/AppSidebar';
import { Card } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table';
import { Badge } from '@/components/ui/badge';
import { FileText, Clock, RefreshCw, Plus } from 'lucide-react';
import { useRouter } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';

interface DraftPO {
  id: string;
  vendorName: string;
  vendorEmail: string;
  itemCount: number;
  totalValue: number;
}

interface POHistory {
  id: string;
  poNumber: string;
  vendorName: string;
  dateCreated: string;
  status: 'draft' | 'sent' | 'confirmed' | 'received';
  itemCount: number;
  totalAmount: number;
}

export default function PurchaseOrdersPageClient() {
  const router = useRouter();
  const [draftPOs, setDraftPOs] = useState<DraftPO[]>([]);
  const [poHistory, setPOHistory] = useState<POHistory[]>([]);
  const [loading, setLoading] = useState(true);

  const fetchPurchaseOrders = useCallback(async () => {
    setLoading(true);
    try {
      const supabase = createClient();
      
      // Fetch all purchase orders with supplier info
      const { data: posData, error: posError } = await supabase
        .from('purchase_orders')
        .select(`
          id,
          po_number,
          total_amount,
          status,
          generated_at,
          supplier_id,
          suppliers (
            id,
            name,
            contact_email
          )
        `)
        .order('generated_at', { ascending: false });

      if (posError) {
        console.error('Error fetching purchase orders:', posError);
        return;
      }

      // Fetch line items for each PO
      const { data: itemsData } = await supabase
        .from('purchase_order_items')
        .select('purchase_order_id, quantity');

      // Count items per PO
      const itemCounts = new Map<string, number>();
      itemsData?.forEach((item: { purchase_order_id: string; quantity: number }) => {
        const current = itemCounts.get(item.purchase_order_id) || 0;
        itemCounts.set(item.purchase_order_id, current + 1);
      });

      // Separate drafts and history
      const drafts: DraftPO[] = [];
      const history: POHistory[] = [];

      (posData || []).forEach((po) => {
        // Handle suppliers - can be array or single object depending on query
        const supplierData = Array.isArray(po.suppliers) 
          ? po.suppliers[0] 
          : po.suppliers;
        
        const itemCount = itemCounts.get(po.id) || 0;
        
        if (po.status === 'draft') {
          drafts.push({
            id: po.id,
            vendorName: supplierData?.name || 'Unknown Supplier',
            vendorEmail: supplierData?.contact_email || 'No email',
            itemCount,
            totalValue: po.total_amount || 0,
          });
        }

        // Add all to history
        history.push({
          id: po.id,
          poNumber: po.po_number,
          vendorName: supplierData?.name || 'Unknown Supplier',
          dateCreated: new Date(po.generated_at).toLocaleDateString(),
          status: po.status as 'draft' | 'sent' | 'confirmed' | 'received',
          itemCount,
          totalAmount: po.total_amount || 0,
        });
      });

      setDraftPOs(drafts);
      setPOHistory(history);
    } catch (error) {
      console.error('Error loading purchase orders:', error);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchPurchaseOrders();
  }, [fetchPurchaseOrders]);

  const getStatusBadge = (status: string) => {
    switch (status) {
      case 'draft':
        return <Badge variant="outline">Draft</Badge>;
      case 'sent':
        return <Badge className="bg-blue-100 text-blue-700">Sent</Badge>;
      case 'confirmed':
        return <Badge className="bg-purple-100 text-purple-700">Confirmed</Badge>;
      case 'received':
        return <Badge className="bg-green-100 text-green-700">Received</Badge>;
      default:
        return <Badge variant="outline">{status}</Badge>;
    }
  };

  const formatCurrency = (amount: number) => {
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: 'USD'
    }).format(amount);
  };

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
                <h1 className="text-3xl font-bold text-slate-900">Purchase Orders</h1>
                <p className="text-slate-600 mt-2">Manage and create purchase orders from AI recommendations</p>
              </div>
              <div className="flex gap-2">
                <Button variant="outline" onClick={fetchPurchaseOrders} disabled={loading}>
                  <RefreshCw className={`w-4 h-4 mr-2 ${loading ? 'animate-spin' : ''}`} />
                  Refresh
                </Button>
                <Button onClick={() => router.push('/dashboard/reorder')}>
                  <Plus className="w-4 h-4 mr-2" />
                  Create New PO
                </Button>
              </div>
            </div>

            {/* Tabs */}
            <Tabs defaultValue="drafts" className="w-full">
              <TabsList>
                <TabsTrigger value="drafts">
                  <FileText className="w-4 h-4 mr-2" />
                  Suggested Drafts ({draftPOs.length})
                </TabsTrigger>
                <TabsTrigger value="history">
                  <Clock className="w-4 h-4 mr-2" />
                  PO History
                </TabsTrigger>
              </TabsList>

              {/* Suggested Drafts Tab */}
              <TabsContent value="drafts" className="space-y-4">
                <Card className="p-6">
                  <h2 className="text-lg font-semibold text-slate-900 mb-4">
                    Auto-Generated Purchase Orders
                  </h2>
                  <p className="text-sm text-slate-600 mb-6">
                    Based on at-risk inventory, the system has automatically grouped items by vendor
                  </p>

                  {loading ? (
                    <div className="text-center py-12">
                      <RefreshCw className="w-8 h-8 text-slate-400 animate-spin mx-auto mb-4" />
                      <p className="text-slate-600">Loading drafts...</p>
                    </div>
                  ) : draftPOs.length === 0 ? (
                    <div className="text-center py-12">
                      <FileText className="w-12 h-12 text-slate-300 mx-auto mb-4" />
                      <p className="text-slate-500">No draft purchase orders at this time</p>
                      <p className="text-sm text-slate-400 mt-2 mb-4">
                        Drafts will appear here when items need reordering
                      </p>
                      <Button variant="outline" onClick={() => router.push('/dashboard/reorder')}>
                        View Reorder Recommendations
                      </Button>
                    </div>
                  ) : (
                    <div className="space-y-4">
                      {draftPOs.map((draft) => (
                        <Card
                          key={draft.id}
                          className="p-5 hover:shadow-md transition-shadow cursor-pointer border-l-4 border-l-violet-600"
                          onClick={() => router.push(`/dashboard/purchase-orders/${draft.id}`)}
                        >
                          <div className="flex items-center justify-between">
                            <div className="flex-1">
                              <h3 className="text-lg font-semibold text-slate-900">
                                Draft PO for {draft.vendorName}
                              </h3>
                              <p className="text-sm text-slate-600 mt-1">
                                {draft.itemCount} items • Est. {formatCurrency(draft.totalValue)}
                              </p>
                              <p className="text-sm text-slate-500 mt-1">
                                Contact: {draft.vendorEmail}
                              </p>
                            </div>
                            <Button>
                              Review & Send
                            </Button>
                          </div>
                        </Card>
                      ))}
                    </div>
                  )}
                </Card>
              </TabsContent>

              {/* PO History Tab */}
              <TabsContent value="history">
                <Card className="p-6">
                  <h2 className="text-lg font-semibold text-slate-900 mb-4">Purchase Order History</h2>
                  <div className="overflow-x-auto">
                    <Table>
                      <TableHeader>
                        <TableRow>
                          <TableHead>PO Number</TableHead>
                          <TableHead>Vendor</TableHead>
                          <TableHead>Date Created</TableHead>
                          <TableHead>Items</TableHead>
                          <TableHead>Total</TableHead>
                          <TableHead>Status</TableHead>
                          <TableHead>Action</TableHead>
                        </TableRow>
                      </TableHeader>
                      <TableBody>
                        {loading ? (
                          <TableRow>
                            <TableCell colSpan={7} className="text-center py-8">
                              <RefreshCw className="w-6 h-6 text-slate-400 animate-spin mx-auto mb-2" />
                              Loading history...
                            </TableCell>
                          </TableRow>
                        ) : poHistory.length === 0 ? (
                          <TableRow>
                            <TableCell colSpan={7} className="text-center py-8 text-slate-500">
                              No purchase order history yet. Create your first PO from the reorder list.
                            </TableCell>
                          </TableRow>
                        ) : (
                          poHistory.map((po) => (
                            <TableRow key={po.id}>
                              <TableCell className="font-medium text-slate-900">{po.poNumber}</TableCell>
                              <TableCell className="text-slate-600">{po.vendorName}</TableCell>
                              <TableCell className="text-slate-600">{po.dateCreated}</TableCell>
                              <TableCell className="text-slate-600">{po.itemCount} items</TableCell>
                              <TableCell className="text-slate-600">{formatCurrency(po.totalAmount)}</TableCell>
                              <TableCell>{getStatusBadge(po.status)}</TableCell>
                              <TableCell>
                                <Button
                                  size="sm"
                                  variant="outline"
                                  onClick={() => router.push(`/dashboard/purchase-orders/${po.id}`)}
                                >
                                  View
                                </Button>
                              </TableCell>
                            </TableRow>
                          ))
                        )}
                      </TableBody>
                    </Table>
                  </div>
                </Card>
              </TabsContent>
            </Tabs>
          </div>
        </div>
      </main>
    </div>
  );
}
