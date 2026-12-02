import { ModuleProvider, Modules } from "@medusajs/framework/utils"
import ShippoService from "./service"
export default ModuleProvider(Modules.FULFILLMENT, { services: [ShippoService] })