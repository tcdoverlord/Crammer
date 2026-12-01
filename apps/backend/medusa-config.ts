import { loadEnv, defineConfig } from '@medusajs/framework/utils'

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
  if (db.protocol !== 'postgresql:' || db.hostname !== '127.0.0.1' || db.port !== '55432' || db.username !== 'crammer' || db.pathname !== '/crammer_dev' || redis.protocol !== 'redis:' || redis.hostname !== '127.0.0.1' || redis.port !== '56379') {
    throw new Error('Crammer local mode refuses a database or Redis URL outside its dedicated local services.')
  }
}

module.exports = defineConfig({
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
      ...(process.env.CRAMMER_LOCAL === '1' ? [{ resolve: '@medusajs/medusa/file', options: { providers: [
        { resolve: '@medusajs/medusa/file-local', id: 'local', options: { backend_url: 'http://127.0.0.1:19000/static' } },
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
})
