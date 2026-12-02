import { AbstractFulfillmentProviderService } from "@medusajs/framework/utils"
import fs from "node:fs"
import path from "node:path"
export default class ShippoService extends AbstractFulfillmentProviderService {
  static identifier = "shippo"
  constructor(_container: any, _options: any) {
    super()
    let root = process.cwd()
    while (true) {
      const file = path.join(root, ".git", "crammer-pro", "shippo-trial", "credentials.json")
      if (fs.existsSync(file)) {
        const value = JSON.parse(fs.readFileSync(file, "utf8"))
        if (typeof value.token !== "string" || !value.token.startsWith("shippo_test_")) throw new Error("Shippo test token required")
        break
      }
      const parent = path.dirname(root)
      if (parent === root) throw new Error("Shippo test credentials missing")
      root = parent
    }
  }
  async getFulfillmentOptions() { return [{ id: "shippo-test-standard", name: "Shippo Test Standard" }] }
  async validateOption(data: Record<string, unknown>) { return data.id === "shippo-test-standard" }
  async validateFulfillmentData(optionData: Record<string, unknown>, _data: Record<string, unknown>) {
    if (!(await this.validateOption(optionData))) throw new Error("Invalid Shippo option")
    return { id: "shippo-test-standard" }
  }
  async canCalculate() { return true }
  async calculatePrice(_optionData: Record<string, unknown>, _data: Record<string, unknown>, context: any) {
    if (context.currency_code !== "usd") throw new Error("Crammer shipping rules require USD")
    const subtotal = context.crammer_merchandise_subtotal
    if (typeof subtotal !== "number" || !Number.isFinite(subtotal) || subtotal < 0) throw new Error("Missing trusted merchandise subtotal")
    return { calculated_amount: Math.round(subtotal * 100) > 5000 ? 0 : 9, is_calculated_price_tax_inclusive: false }
  }
  async createFulfillment(): Promise<never> { throw new Error("Shippo label purchasing is not enabled in registration stage") }
  async cancelFulfillment(): Promise<never> { throw new Error("Shippo cancellation is not enabled in registration stage") }
  async createReturnFulfillment(): Promise<never> { throw new Error("Shippo returns are not enabled in registration stage") }
  async getFulfillmentDocuments(): Promise<never[]> { return [] }
  async getReturnDocuments(): Promise<never[]> { return [] }
  async getShipmentDocuments(): Promise<never[]> { return [] }
  async retrieveDocuments(): Promise<void> { throw new Error("No Shippo documents available") }
}