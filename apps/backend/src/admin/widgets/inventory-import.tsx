import { defineWidgetConfig } from "@medusajs/admin-sdk"
import { Button, Container, Heading } from "@medusajs/ui"
import { useState } from "react"

type Row = { sku: string; location: string; stocked_quantity: number }
type Plan = Row & { item: string; loc: string; old: number | null; reserved: number }
async function api(path: string, body?: object) {
  const r = await fetch(`/admin/${path}`, { credentials: "same-origin", ...(body ? { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) } : {}) })
  if (!r.ok) throw new Error(`${r.status}: ${(await r.json().catch(() => ({}))).message || path}`)
  return r.json()
}
function parse(s: string): Row[] {
  const lines = s.replace(/^\uFEFF/, "").trim().split(/\r?\n/).filter(x => x.trim())
  if (lines.shift()?.trim().toLowerCase() !== "sku,location,stocked_quantity") throw new Error("Expected header: sku,location,stocked_quantity")
  if (!lines.length || lines.length > 500) throw new Error("Use 1 to 500 rows")
  const seen = new Set<string>()
  return lines.map((line, i) => {
    const cells = line.split(",").map(x => x.trim())
    const [sku, location, qty] = cells
    if (cells.length !== 3 || !sku || !location || !/^\d+$/.test(qty) || !Number.isSafeInteger(Number(qty)) || Number(qty) > 1000000 || line.includes('"')) throw new Error(`Invalid row ${i + 2}; use plain unquoted CSV`)
    const key = JSON.stringify([sku, location])
    if (seen.has(key)) throw new Error(`Duplicate SKU/location at row ${i + 2}`)
    seen.add(key)
    return { sku, location, stocked_quantity: Number(qty) }
  })
}
const Widget = () => {
  const [plan, setPlan] = useState<Plan[]>([])
  const [busy, setBusy] = useState(false)
  const [message, setMessage] = useState("")
  async function resolve(row: Row): Promise<Plan> {
    const items = await api(`inventory-items?sku=${encodeURIComponent(row.sku)}&limit=100`)
    const matches = items.inventory_items.filter((x: any) => x.sku === row.sku)
    if (matches.length !== 1) throw new Error(`${row.sku}: expected exactly one inventory item; create/link it to its variant first`)
    const locations = await api(`stock-locations?q=${encodeURIComponent(row.location)}&limit=100`)
    const locs = locations.stock_locations.filter((x: any) => x.name === row.location)
    if (locs.length !== 1) throw new Error(`${row.location}: location missing or ambiguous`)
    const item = matches[0].id, loc = locs[0].id
    const levels = await api(`inventory-items/${item}/location-levels?limit=100`)
    const level = levels.inventory_levels.find((x: any) => x.location_id === loc)
    const reserved = Number(level?.reserved_quantity || 0)
    if (row.stocked_quantity < reserved) throw new Error(`${row.sku}: quantity below reserved stock`)
    return { ...row, item, loc, old: level ? Number(level.stocked_quantity) : null, reserved }
  }
  async function preview(file: File) {
    setBusy(true); setPlan([]); setMessage("")
    try {
      if (file.size > 1024 * 1024) throw new Error("CSV exceeds 1 MB")
      const rows = parse(await file.text()); const next: Plan[] = []
      for (const row of rows) next.push(await resolve(row))
      setPlan(next); setMessage("Preview ready. No stock changed.")
    } catch(e) { setMessage(String(e)) } finally { setBusy(false) }
  }
  async function apply() {
    if (!window.confirm(`Set absolute stock quantities for ${plan.length} rows?`)) return
    setBusy(true); const results: string[] = []
    try {
      for (const row of plan) {
        try {
          const fresh = await resolve(row)
          if (fresh.item !== row.item || fresh.loc !== row.loc || fresh.old !== row.old || fresh.reserved !== row.reserved) throw new Error("Stock changed since preview; preview again")
          const base = `inventory-items/${row.item}/location-levels`
          await api(row.old === null ? base : `${base}/${row.loc}`, row.old === null ? { location_id: row.loc, stocked_quantity: row.stocked_quantity } : { stocked_quantity: row.stocked_quantity })
          const verified = await resolve(row)
          if (verified.old !== row.stocked_quantity) throw new Error("Readback mismatch")
          results.push(`PASS ${row.sku}`)
        } catch(e) { results.push(`FAIL ${row.sku}: ${String(e)}`) }
      }
    } finally { setPlan([]); setMessage(results.join("\n")); setBusy(false) }
  }
  function template() {
    const url = URL.createObjectURL(new Blob(["sku,location,stocked_quantity\n"], {type:"text/csv"}))
    const a = document.createElement("a"); a.href=url; a.download="inventory-template.csv"; a.click(); URL.revokeObjectURL(url)
  }
  return <Container className="flex flex-col gap-4 p-6">
    <Heading level="h2">Import inventory CSV</Heading>
    <p>Set absolute stock quantities for existing inventory SKUs. Missing location levels are created.</p>
    <div className="flex gap-3 items-center"><Button variant="secondary" onClick={template}>Download template</Button><input type="file" accept=".csv,text/csv" disabled={busy} onChange={e => { const f=e.target.files?.[0]; if(f) void preview(f); e.target.value="" }} /></div>
    {plan.length > 0 && <><div className="overflow-auto"><table className="w-full text-left"><thead><tr><th>SKU</th><th>Location</th><th>Current</th><th>New</th></tr></thead><tbody>{plan.map(r => <tr key={`${r.item}:${r.loc}`}><td>{r.sku}</td><td>{r.location}</td><td>{r.old ?? "Missing"}</td><td>{r.stocked_quantity}</td></tr>)}</tbody></table></div><Button disabled={busy} onClick={() => void apply()}>Apply inventory import</Button></>}
    {busy && <p>Working...</p>}{message && <pre className="whitespace-pre-wrap text-sm">{message}</pre>}
  </Container>
}
export const config = defineWidgetConfig({ zone: "inventory_item.list.before" })
export default Widget
