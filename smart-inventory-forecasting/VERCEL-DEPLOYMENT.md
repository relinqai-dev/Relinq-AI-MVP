# Vercel Deployment Guide

## Quick Start

### 1. Prerequisites
- Vercel account (sign up at [vercel.com](https://vercel.com))
- Supabase project created
- OpenAI API key (for AI features)

### 2. Environment Variables

Set these in Vercel Dashboard → Settings → Environment Variables:

#### Required Variables:
```
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
OPENAI_API_KEY=sk-your-key
NEXTAUTH_SECRET=generate-with-openssl-rand-base64-32
```

#### Optional Variables:
```
FORECASTING_SERVICE_URL=https://your-forecasting-service.com
NODE_ENV=production
```

### 3. Deploy

#### Option A: Vercel Dashboard
1. Go to [vercel.com/new](https://vercel.com/new)
2. Import your GitHub repository
3. Configure:
   - Framework Preset: Next.js
   - Root Directory: `smart-inventory-forecasting`
   - Build Command: `npm run build`
   - Output Directory: `.next`
4. Add environment variables
5. Click "Deploy"

#### Option B: Vercel CLI
```bash
cd smart-inventory-forecasting
npm install -g vercel
vercel login
vercel --prod
```

### 4. Post-Deployment

1. **Run Database Migrations**
   - Go to Supabase Dashboard → SQL Editor
   - Run migrations in order:
     - `001_initial_schema.sql`
     - `002_add_user_profiles.sql`
     - `003_comprehensive_retail_gas_station_schema.sql`

2. **Configure Supabase Auth**
   - Go to Supabase Dashboard → Authentication → URL Configuration
   - Add your Vercel URL to:
     - Site URL: `https://your-app.vercel.app`
     - Redirect URLs: `https://your-app.vercel.app/**`

3. **Test Health Check**
   ```bash
   curl https://your-app.vercel.app/api/health
   ```

4. **Verify Deployment**
   - Visit your Vercel URL
   - Test sign up / sign in
   - Create a store
   - Add inventory items

## Troubleshooting

### Build Fails
- Check environment variables are set
- Verify Node.js version (20.x)
- Check build logs in Vercel dashboard

### Health Check Returns 503
- Verify Supabase credentials
- Check database migrations ran
- Verify environment variables

### Authentication Not Working
- Check Supabase redirect URLs
- Verify `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY`
- Check middleware configuration

## Monitoring

- **Health Check:** `https://your-app.vercel.app/api/health`
- **Vercel Logs:** Dashboard → Your Project → Logs
- **Supabase Logs:** Supabase Dashboard → Logs

