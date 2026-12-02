import { loadEnv, defineConfig } from '@medusajs/framework/utils'

import fs from 'node:fs'
import path from 'node:path'

loadEnv(process.env.NODE_ENV || 'development', process.cwd())

const redisUrl = process.env.REDIS_URL
const workerMode = process.env.MEDUSA_WORKER_MODE || 'shared'
if (workerMode !== 'shared' && workerMode !== 'server' && workerMode !== 'worker') {
  throw new Error('Invalid MEDUSA_WORKER_MODE: use shared, server or worker.')
}
if (workerMode !== 'shared' && !redisUrl) {
  throw new Error('Separate server/worker mode requires Redis.')
}
if (process.env.CRAMMER_LOCAL === '1') {
  const db = new URL(process.env.DATABASE_URL || '')
  const redis = new URL(redisUrl || '')
  if (db.protocol !== 'postgresql:' || db.hostname !== '127.0.0.1' || db.port !== '55433' || db.username !== 'crammer' || db.pathname !== '/crammer_test' || redis.protocol !== 'redis:' || redis.hostname !== '127.0.0.1' || redis.port !== '56380') {
    throw new Error('Crammer local mode refuses a database or Redis URL outside its dedicated local services.')
  }
}


// Crammer local storage extension. Credentials remain in untracked Git metadata.
function getCrammerStorageOptions() {
  if (process.env.CRAMMER_LOCAL !== '1') return undefined
  let root = process.cwd()
  let settings = ''
  while (true) {
    const candidate = path.join(root, '.git', 'crammer-pro', 'settings.env')
    if (fs.existsSync(candidate)) { settings = candidate; break }
    const parent = path.dirname(root)
    if (parent === root) throw new Error('Crammer local S3 settings not found.')
    root = parent
  }
  const values: Record<string, string> = {}
  for (const line of fs.readFileSync(settings, 'utf8').split(/\r?\n/)) {
    if (!line.trim() || line.startsWith('#')) continue
    const match = /^([A-Z_][A-Z0-9_]*)=(.*)$/.exec(line)
    if (!match || Object.prototype.hasOwnProperty.call(values, match[1])) throw new Error('Invalid Crammer S3 settings.')
    values[match[1]] = match[2]
  }
  const api = Number(process.env.PORT)
  if (!Number.isInteger(api) || values.PRO_S3_PORT !== String(api + 10100) || values.PRO_MEDIA_PORT !== String(api + 10200) ||
      !/^crammer[0-9a-f]{13}$/.test(values.PRO_S3_ACCESS || '') || !/^[0-9a-f]{64}$/.test(values.PRO_S3_SECRET || '')) {
    throw new Error('Invalid local S3 credentials or ports.')
  }
  return {
    file_url: `http://127.0.0.1:${values.PRO_MEDIA_PORT}`,
    access_key_id: values.PRO_S3_ACCESS,
    secret_access_key: values.PRO_S3_SECRET,
    region: 'us-east-1',
    bucket: 'crammer-media',
    endpoint: `http://127.0.0.1:${values.PRO_S3_PORT}`,
    prefix: 'catalog/',
    cache_control: 'public, max-age=60',
    additional_client_config: { forcePathStyle: true, requestChecksumCalculation: 'WHEN_REQUIRED', responseChecksumValidation: 'WHEN_REQUIRED' },
  }
}
const localStorageOptions = getCrammerStorageOptions()

function getCrammerStripeOptions() {
  let root = process.cwd()
  while (true) {
    const file = path.join(root, '.git', 'crammer-pro', 'stripe-trial', 'credentials.json')
    if (fs.existsSync(file)) {
      const v = JSON.parse(fs.readFileSync(file, 'utf8'))
      if (!/^sk_test_[A-Za-z0-9]+$/.test(v.apiKey) || !/^whsec_[A-Za-z0-9]+$/.test(v.webhookSecret)) throw new Error('Invalid Stripe test credentials.')
      return { apiKey: v.apiKey, webhookSecret: v.webhookSecret }
    }
    const parent = path.dirname(root)
    if (parent === root) throw new Error('Crammer Stripe credentials not found.')
    root = parent
  }
}

// TCD_GOOGLE_OAUTH_V1: local-only credentials, never tracked by Git.
function crammerGoogleOptions() {
  const file = path.resolve(process.cwd(), '../../.git/crammer-pro/google-oauth/credentials.json')
  return JSON.parse(fs.readFileSync(file, 'utf8'))
}
module.exports = defineConfig((/* TCD_MEDIA_UPLOAD_V3 */ (config: NonNullable<Parameters<typeof defineConfig>[0]>) => ({ ...config, admin: { ...config.admin, maxUploadFileSize: 10 * 1024 * 1024 } }))({
  projectConfig: {
    databaseUrl: process.env.DATABASE_URL,
    redisUrl,
    workerMode,
    http: {
      storeCors: process.env.STORE_CORS!,
      adminCors: process.env.ADMIN_CORS!,
      authCors: process.env.AUTH_CORS!,
      jwtSecret: process.env.JWT_SECRET,
      cookieSecret: process.env.COOKIE_SECRET,
    },
  },
  admin: { disable: workerMode === 'worker' },
  ...(redisUrl ? {
    modules: [
      ...(process.env.CRAMMER_LOCAL === '1' ? [{ resolve: '@medusajs/medusa/auth', options: { providers: [
        { resolve: '@medusajs/medusa/auth-emailpass', id: 'emailpass' },
        { resolve: '@medusajs/medusa/auth-google', id: 'google', options: crammerGoogleOptions() },
      ] } }] : []),
      ...(process.env.CRAMMER_LOCAL === '1' ? [{ resolve: '@medusajs/medusa/fulfillment', options: { providers: [
        { resolve: '@medusajs/medusa/fulfillment-manual', id: 'manual' },
        { resolve: './src/modules/crammer-shippo', id: 'test', options: {} },
      ] } }] : []),
      ...(process.env.CRAMMER_LOCAL === '1' ? [{ resolve: '@medusajs/medusa/payment', options: { providers: [
        { resolve: '@medusajs/medusa/payment-stripe', id: 'stripe', options: getCrammerStripeOptions() },
      ] } }] : []),
      ...(process.env.CRAMMER_LOCAL === '1' ? [{ resolve: '@medusajs/medusa/file', options: { providers: [
        { resolve: '@medusajs/medusa/file-s3', id: 's3', options: localStorageOptions! },
      ] } }] : []),
      { resolve: '@medusajs/medusa/event-bus-redis', options: { redisUrl } },
      { resolve: '@medusajs/medusa/workflow-engine-redis', options: { redis: { redisUrl } } },
      { resolve: '@medusajs/medusa/caching', options: { providers: [
        { resolve: '@medusajs/caching-redis', id: 'caching-redis', is_default: true, options: { redisUrl } },
      ] } },
      { resolve: '@medusajs/medusa/locking', options: { providers: [
        { resolve: '@medusajs/medusa/locking-redis', id: 'locking-redis', is_default: true, options: { redisUrl } },
      ] } },
    ],
  } : {}),
}))
