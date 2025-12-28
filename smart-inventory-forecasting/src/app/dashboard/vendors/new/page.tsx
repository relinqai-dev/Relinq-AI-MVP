import { requireAuth } from '@/lib/auth-guard'
import NewVendorClient from './new-vendor-client'

export default async function NewVendorPage() {
  await requireAuth()

  return <NewVendorClient />
}


