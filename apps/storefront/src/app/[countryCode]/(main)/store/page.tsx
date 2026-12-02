import { Metadata } from "next"
import { notFound } from "next/navigation"
import { getRegion } from "@lib/data/regions"
import PaginatedProducts from "@modules/store/templates/paginated-products"

export const metadata: Metadata = {
  title: "Store",
  description: "Explore all of our products.",
}
export const dynamic = "force-dynamic"

export default async function StorePage(props: {
  params: Promise<{ countryCode: string }>
  searchParams: Promise<{ page?: string; sortBy?: string }>
}) {
  const { countryCode } = await props.params
  const query = await props.searchParams
  const region = await getRegion(countryCode)
  if (!region) notFound()
  const page = Math.max(1, Number.parseInt(query.page || "1", 10) || 1)
  const sortBy = query.sortBy === "price_asc" || query.sortBy === "price_desc"
    ? query.sortBy : "created_at"
  return (
    <div className="content-container py-12">
      <h1 className="text-2xl-semi mb-8">All products</h1>
      <nav className="flex flex-wrap gap-6 mb-8" aria-label="Catalog sorting">
        <a href={`/${countryCode}/store?sortBy=created_at`}>Latest Arrivals</a>
        <a href={`/${countryCode}/store?sortBy=price_asc`}>Price: Low to High</a>
        <a href={`/${countryCode}/store?sortBy=price_desc`}>Price: High to Low</a>
        <a href={`/${countryCode}/search`}>Search products</a>
      </nav>
      <PaginatedProducts countryCode={countryCode} page={page} sortBy={sortBy} />
    </div>
  )
}