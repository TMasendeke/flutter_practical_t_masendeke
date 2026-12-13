"""Deterministically generate assets/data/activity.json (1,000 seeded items, seed 42)."""
import datetime
import json
import random

rng = random.Random(42)
merchants = ["Shoprite Harare", "ZESA Prepaid", "Fuel Depot", "Baker's Inn",
             "OK Supermarket", "TelOne", "Steward Bank Transfer", "Econet Airtime",
             "DStv Zimbabwe", "Tinotenda Café", "Pharmacy Central", "City Parking",
             "Zimpost", "Rainbow Towers", "TM Pick n Pay", "Harare International Airport", "National Railways of Zimbabwe", "Zimnat Insurance", "Zimbabwe Revenue Authority", "Harare City Council"]
notes = ["Card purchase", "Wallet top-up", "Transfer sent", "Transfer received",
         "Bill payment", "Airtime purchase", "Refund", "Subscription payment", "Cash withdrawal", "Online purchase"]
items = []
base = datetime.datetime(2026, 12, 12, 9, 0)
for i in range(1000):
    amt = rng.choice([-1, 1]) * rng.randint(150, 250000) / 100
    if rng.random() < 0.72:
        amt = -abs(amt)
    dt = base - datetime.timedelta(hours=rng.randint(0, 24 * 180), minutes=rng.randint(0, 59))
    items.append({"id": f"act-{i+1:04d}", "merchant": rng.choice(merchants),
                  "note": rng.choice(notes), "amount": round(amt, 2),
                  "currency": "USD", "date": dt.isoformat(timespec='minutes')})
items.sort(key=lambda x: x["date"], reverse=True)
with open("assets/data/activity.json", "w") as f:
    json.dump(items, f, indent=0)
print(f"wrote {len(items)} items")