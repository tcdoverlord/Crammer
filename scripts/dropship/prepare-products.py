"""Offline supplier CSV to draft Medusa Admin API payloads. Python 3.10+."""
import argparse
import csv
import json
import re
from decimal import Decimal, ROUND_CEILING
from pathlib import Path
from urllib.parse import urlparse

FIELDS = {"title", "sku", "supplier_url", "cost", "shipping", "size", "color"}

def money(value):
    n = Decimal(value)
    if not n.is_finite() or n < 0 or n > 100000 or n.as_tuple().exponent < -2:
        raise ValueError("Invalid USD amount")
    return n

def convert(rows, margin=Decimal("0.40")):
    if not Decimal("0") < margin < Decimal("0.90"):
        raise ValueError("Margin must be between 0 and 0.90")
    seen = set()
    products = []
    for row in rows:
        if not FIELDS.issubset(row) or any(not row[k] or not row[k].strip() for k in FIELDS):
            raise ValueError("Missing required field")
        sku = row["sku"].strip()
        if sku.casefold() in seen:
            raise ValueError("Duplicate SKU: " + sku)
        seen.add(sku.casefold())
        url = urlparse(row["supplier_url"])
        if url.scheme != "https" or not url.hostname or url.username or url.password:
            raise ValueError("Supplier URL must be HTTPS")
        cost, shipping = money(row["cost"]), money(row["shipping"])
        price = ((cost + shipping + Decimal("0.30")) /
                 (1 - margin - Decimal("0.029"))).quantize(Decimal("0.01"), rounding=ROUND_CEILING)
        size, color = row["size"].strip(), row["color"].strip()
        products.append({"title": row["title"].strip(), "status": "draft",
            "options": [{"title": "Size", "values": [size]}, {"title": "Color", "values": [color]}],
            "variants": [{"title": size + " / " + color, "sku": sku,
                "options": {"Size": size, "Color": color}, "manage_inventory": True,
                "prices": [{"currency_code": "usd", "amount": float(price)}],
                "metadata": {"supplier_url": row["supplier_url"], "supplier_sku": sku,
                    "supplier_cost_usd": str(cost), "supplier_shipping_usd": str(shipping)}}]})
    return products

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("csv_file", type=Path)
    p.add_argument("output", type=Path)
    p.add_argument("--margin", type=Decimal, default=Decimal("0.40"))
    args = p.parse_args()
    with args.csv_file.open(encoding="utf-8-sig", newline="") as f:
        products = convert(csv.DictReader(f), args.margin)
    with args.output.open("x", encoding="utf-8") as f:
        json.dump(products, f, indent=2)
    print(f"Prepared {len(products)} draft payloads; no store changes.")

if __name__ == "__main__":
    main()
