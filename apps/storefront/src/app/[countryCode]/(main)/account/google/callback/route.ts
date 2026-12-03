import { NextRequest, NextResponse } from "next/server"
import { timingSafeEqual } from "node:crypto"
import { revalidateTag } from "next/cache"
export const dynamic = "force-dynamic"
const backend = (process.env.NEXT_PUBLIC_MEDUSA_BACKEND_URL || "http://127.0.0.1:19001").replace(/\/+$/, "")
const account = (process.env.NEXT_PUBLIC_BASE_URL || "http://127.0.0.1:18001").replace(/\/+$/, "") + "/us/account"
function claims(token: string) {
  // Only decode tokens received directly from the trusted local Medusa API.
  const parts = token.split(".")
  if (parts.length !== 3) throw new Error("token")
  const c = JSON.parse(Buffer.from(parts[1], "base64url").toString("utf8"))
  if (c.actor_type !== "customer" || typeof c.actor_id !== "string") throw new Error("actor")
  return c
}
export async function GET(request: NextRequest) {
  const state = request.nextUrl.searchParams.get("state") || ""
  const expected = request.cookies.get("_crammer_google_state")?.value || ""
  const code = request.nextUrl.searchParams.get("code")
  let response: NextResponse
  try {
    if (!code || request.nextUrl.searchParams.has("error") || !/^[a-f0-9]{64}$/.test(state) || !/^[a-f0-9]{64}$/.test(expected) || !timingSafeEqual(Buffer.from(state),Buffer.from(expected))) throw new Error("state")
    const key = process.env.NEXT_PUBLIC_MEDUSA_PUBLISHABLE_KEY
    if (!key) throw new Error("configuration")
    const query = new URLSearchParams({code,state})
    const r = await fetch(backend+"/auth/customer/google/callback?"+query,{cache:"no-store",redirect:"error"})
    const result = await r.json()
    if (!r.ok || typeof result.token !== "string" || result.verification_required) throw new Error("exchange")
    let token = result.token as string
    const c = claims(token)
    const headers = () => ({authorization:`Bearer ${token}`,"x-publishable-api-key":key,"content-type":"application/json"})
    if (c.actor_id === "") {
      const email = c.user_metadata?.email
      if (typeof email !== "string" || !email.includes("@")) throw new Error("identity metadata")
      const created = await fetch(backend+"/store/customers",{method:"POST",headers:headers(),body:JSON.stringify({email}),cache:"no-store",redirect:"error"})
      if (!created.ok) throw new Error("registration")
      const refreshed = await fetch(backend+"/auth/token/refresh",{method:"POST",headers:headers(),cache:"no-store",redirect:"error"})
      const fresh = await refreshed.json()
      if (!refreshed.ok || typeof fresh.token !== "string" || fresh.verification_required) throw new Error("refresh")
      token = fresh.token
    }
    const actor = claims(token).actor_id
    if (!actor) throw new Error("unbound token")
    const me = await fetch(backend+"/store/customers/me",{headers:headers(),cache:"no-store",redirect:"error"})
    if (!me.ok || (await me.json()).customer?.id !== actor) throw new Error("customer")
    const cacheId = request.cookies.get("_medusa_cache_id")?.value
    if (cacheId) revalidateTag(`customers-${cacheId}`,{expire:0})
    response = NextResponse.redirect(account,303)
    response.cookies.set("_medusa_jwt",token,{httpOnly:true,sameSite:"lax",path:"/",maxAge:604800,secure:process.env.NODE_ENV === "production"})
    response.cookies.set("_medusa_pending_customer","",{path:"/",maxAge:0,httpOnly:true})
  } catch {
    response = new NextResponse("Google sign-in could not finish. If you already have an account, use your original sign-in method. Return to /us/account to retry.",{status:400})
  }
  response.cookies.set("_crammer_google_state","",{path:"/us/account/google",maxAge:0,httpOnly:true,sameSite:"lax"})
  response.headers.set("Cache-Control","no-store")
  response.headers.set("Referrer-Policy","no-referrer")
  return response
}
