/**
 * API route for inventory metrics
 * Provides real-time inventory statistics for dashboard
 * Requirements: 4.5 - Business impact prioritization
 */

import { NextResponse } from 'next/server'
import { createClient } from '@/lib/supabase/server'
import { InventoryMetrics } from '@/types/business'

// Threshold constants for stock status
const LOW_STOCK_THRESHOLD = 10
const REORDER_THRESHOLD = 20

export async function GET() {
  try {
    const supabase = await createClient()
    
    // Get authenticated user
    const { data: { user }, error: authError } = await supabase.auth.getUser()
    if (authError || !user) {
      return NextResponse.json(
        { success: false, error: 'Unauthorized' },
        { status: 401 }
      )
    }

    // Fetch all inventory items for the user
    const { data: inventoryData, error } = await supabase
      .from('inventory_items')
      .select('current_stock, unit_cost')
      .eq('user_id', user.id)

    if (error) {
      console.error('Error querying inventory:', error)
      throw error
    }

    // If no data, return zero metrics
    if (!inventoryData || inventoryData.length === 0) {
      const emptyMetrics: InventoryMetrics = {
        total_items: 0,
        low_stock_items: 0,
        out_of_stock_items: 0,
        items_needing_reorder: 0,
        total_inventory_value: 0
      }
      return NextResponse.json({
        success: true,
        data: emptyMetrics
      })
    }

    // Type for inventory data items
    interface InventoryDataItem {
      current_stock: number | null
      unit_cost: number | null
    }

    // Calculate real metrics from database
    const metrics: InventoryMetrics = {
      total_items: inventoryData.length,
      low_stock_items: inventoryData.filter((item: InventoryDataItem) => 
        (item.current_stock ?? 0) > 0 && (item.current_stock ?? 0) < LOW_STOCK_THRESHOLD
      ).length,
      out_of_stock_items: inventoryData.filter((item: InventoryDataItem) => 
        (item.current_stock ?? 0) === 0
      ).length,
      items_needing_reorder: inventoryData.filter((item: InventoryDataItem) => 
        (item.current_stock ?? 0) < REORDER_THRESHOLD
      ).length,
      total_inventory_value: inventoryData.reduce((sum: number, item: InventoryDataItem) => 
        sum + ((item.current_stock ?? 0) * (item.unit_cost ?? 0)), 0
      )
    }

    return NextResponse.json({
      success: true,
      data: metrics
    })

  } catch (error) {
    console.error('Error fetching inventory metrics:', error)
    return NextResponse.json(
      { 
        success: false, 
        error: 'Failed to fetch inventory metrics' 
      },
      { status: 500 }
    )
  }
}