import { requireAuth } from '@/lib/auth-guard'
import ImportClient from './import-client'

export default async function ImportPage() {
  await requireAuth()

  return <ImportClient />
}


