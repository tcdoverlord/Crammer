import { NextResponse } from "next/server"
export const dynamic = "force-dynamic"
export async function GET() {
  const origin = (process.env.NEXT_PUBLIC_BASE_URL || "http://127.0.0.1:18001").replace(/\/+$/, "")
  try {
    const r = await fetch((process.env.NEXT_PUBLIC_MEDUSA_BACKEND_URL || "http://127.0.0.1:19001").replace(/\/+$/, "") + "/auth/customer/google", {method:"POST", headers:{"content-type":"application/json"}, body:JSON.stringify({callback_url:origin+"/us/account/google/callback"}), cache:"no-store"})
    if (!r.ok) throw new Error("auth")
    const {location} = await r.json()
    const url = new URL(location)
    const state = url.searchParams.get("state")
    if(url.origin !== "https://accounts.google.com" || !state || !/^[a-f0-9]{64}$/.test(state)) throw new Error("state")
    const response = NextResponse.redirect(url)
    response.cookies.set("_crammer_google_state",state,{httpOnly:true,sameSite:"lax",path:"/us/account/google",maxAge:600,secure:process.env.NODE_ENV === "production"})
    response.headers.set("Cache-Control","no-store")
    return response
  } catch { return new NextResponse("Google sign-in could not start. Return to your account and try again.",{status:502}) }
}
