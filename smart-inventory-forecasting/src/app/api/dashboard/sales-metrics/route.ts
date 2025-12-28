/**
 * API route for sales metrics
 * Provides real-time sales statistics for dashboard
 * Requirements: 4.5 - Business impact prioritization
 */

import { NextResponse } from 'next/server'
import { createClient } from '@/lib/supabase/server'
import { SalesMetrics } from '@/types/business'

interface SalesRow {
  sku: string
  item_name: string | null
  quantity_sold: number
  unit_price: number | null
}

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

    // Calculate date ranges
    const now = new Date()
    const sevenDaysAgo = new Date(now)
    sevenDaysAgo.setDate(now.getDate() - 7)
    
    const thirtyDaysAgo = new Date(now)
    thirtyDaysAgo.setDate(now.getDate() - 30)
    
    const fourteenDaysAgo = new Date(now)
    fourteenDaysAgo.setDate(now.getDate() - 14)

    // Get 7-day sales
    const { data: sales7Days, error: sales7Error } = await supabase
      .from('sales_data')
      .select('sku, item_name, quantity_sold, unit_price')
      .eq('user_id', user.id)
      .gte('sale_date', sevenDaysAgo.toISOString().split('T')[0])

    // Get 30-day sales
    const { data: sales30Days, error: sales30Error } = await supabase
      .from('sales_data')
      .select('quantity_sold, unit_price')
      .eq('user_id', user.id)
      .gte('sale_date', thirtyDaysAgo.toISOString().split('T')[0])

    // Get previous 7 days (8-14 days ago) for trend comparison
    const { data: salesPrevWeek, error: salesPrevError } = await supabase
      .from('sales_data')
      .select('quantity_sold, unit_price')
      .eq('user_id', user.id)
      .gte('sale_date', fourteenDaysAgo.toISOString().split('T')[0])
      .lt('sale_date', sevenDaysAgo.toISOString().split('T')[0])

    if (sales7Error || sales30Error || salesPrevError) {
      console.error('Sales query error:', { sales7Error, sales30Error, salesPrevError })
      throw new Error('Database query failed')
    }

    // If no data, return empty metrics
    if (!sales7Days || sales7Days.length === 0) {
      const emptyMetrics: SalesMetrics = {
        total_sales_7_days: 0,
        total_sales_30_days: 0,
        top_selling_items: [],
        sales_trend: 'stable'
      }
      return NextResponse.json({
        success: true,
        data: emptyMetrics
      })
    }

    // Calculate 7-day total
    const total7Days = sales7Days.reduce((sum: number, sale: SalesRow) => 
      sum + ((sale.quantity_sold || 0) * (sale.unit_price || 0)), 0)
    
    // Calculate 30-day total
    const total30Days = (sales30Days || []).reduce((sum: number, sale: { quantity_sold: number; unit_price: number | null }) => 
      sum + ((sale.quantity_sold || 0) * (sale.unit_price || 0)), 0)

    // Calculate previous week total for trend
    const totalPrevWeek = (salesPrevWeek || []).reduce((sum: number, sale: { quantity_sold: number; unit_price: number | null }) => 
      sum + ((sale.quantity_sold || 0) * (sale.unit_price || 0)), 0)

    // Aggregate sales by SKU for top selling items
    const salesBySku = sales7Days.reduce((acc: Record<string, { sku: string; name: string; quantity: number; revenue: number }>, sale: SalesRow) => {
      if (!acc[sale.sku]) {
        acc[sale.sku] = {
          sku: sale.sku,
          name: sale.item_name || 'Unknown',
          quantity: 0,
          revenue: 0
        }
      }
      acc[sale.sku].quantity += sale.quantity_sold || 0
      acc[sale.sku].revenue += (sale.quantity_sold || 0) * (sale.unit_price || 0)
      return acc
    }, {} as Record<string, { sku: string; name: string; quantity: number; revenue: number }>)

    // Convert to array and sort by quantity sold
    const topSellingItems = Object.values(salesBySku)
      .sort((a, b) => b.quantity - a.quantity)
      .slice(0, 5)
      .map(item => ({
        sku: item.sku,
        name: item.name,
        quantity_sold: item.quantity,
        revenue: item.revenue
      }))

    // Determine sales trend
    let salesTrend: 'increasing' | 'decreasing' | 'stable' = 'stable'
    if (totalPrevWeek > 0) {
      const changePercent = ((total7Days - totalPrevWeek) / totalPrevWeek) * 100
      if (changePercent > 10) salesTrend = 'increasing'
      else if (changePercent < -10) salesTrend = 'decreasing'
    } else if (total7Days > 0) {
      salesTrend = 'increasing'
    }

    const metrics: SalesMetrics = {
      total_sales_7_days: Math.round(total7Days * 100) / 100,
      total_sales_30_days: Math.round(total30Days * 100) / 100,
      top_selling_items: topSellingItems,
      sales_trend: salesTrend
    }

    return NextResponse.json({
      success: true,
      data: metrics
    })

  } catch (error) {
    console.error('Error fetching sales metrics:', error)
    return NextResponse.json(
      { 
        success: false, 
        error: 'Failed to fetch sales metrics' 
      },
      { status: 500 }
    )
  }
}