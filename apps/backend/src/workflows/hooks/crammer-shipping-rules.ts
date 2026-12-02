import { listShippingOptionsForCartWithPricingWorkflow } from "@medusajs/medusa/core-flows"
import { StepResponse } from "@medusajs/framework/workflows-sdk"

listShippingOptionsForCartWithPricingWorkflow.hooks.setCalculatedShippingPricingContext(
  async ({ input }, { container }) => {
    const query = container.resolve("query")
    const { data: carts } = await query.graph({
      entity: "cart", filters: { id: input.cart_id }, fields: ["id", "item_subtotal"]
    })
    const raw = carts[0]?.item_subtotal
    if (raw == null) throw new Error("Cart merchandise subtotal unavailable")
    const subtotal = Number(raw)
    if (!Number.isFinite(subtotal) || subtotal < 0) throw new Error("Invalid cart merchandise subtotal")
    return new StepResponse({ crammer_merchandise_subtotal: subtotal })
  }
)