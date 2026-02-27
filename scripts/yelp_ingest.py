import json
import os
import random
import string
from datetime import datetime, timezone
from decimal import Decimal

import boto3


DEFAULT_CUISINES = ["Chinese", "Italian", "Japanese", "Mexican", "Thai"]
DEFAULT_COUNT_PER_CUISINE = 200


def _random_id(prefix):
  suffix = "".join(random.choices(string.ascii_lowercase + string.digits, k=12))
  return f"{prefix}-{suffix}"


def _mock_business(cuisine, location, index):
  street_no = random.randint(1, 999)
  street = random.choice(["Broadway", "5th Ave", "Madison Ave", "Lexington Ave", "7th Ave"])
  zip_code = str(random.randint(10000, 10250))
  return {
    "id": _random_id(cuisine.lower()),
    "name": f"{cuisine} Spot {index + 1}",
    "location": {
      "display_address": [f"{street_no} {street}", location],
      "zip_code": zip_code,
    },
    "coordinates": {
      "latitude": 40.7 + random.random() * 0.1,
      "longitude": -74.0 + random.random() * 0.1,
    },
    "review_count": random.randint(10, 500),
    "rating": round(random.uniform(3.0, 5.0), 1),
  }


def _to_decimal(value):
  return Decimal(str(value)) if value is not None else None


def main():
  table_name = os.environ.get("DYNAMODB_TABLE_NAME", "yelp-restaurants")
  location = os.environ.get("YELP_LOCATION", "Manhattan")
  cuisines = os.environ.get("CUISINES")
  cuisines = [c.strip() for c in cuisines.split(",")] if cuisines else DEFAULT_CUISINES
  count_per_cuisine = int(os.environ.get("COUNT_PER_CUISINE", DEFAULT_COUNT_PER_CUISINE))

  dynamodb = boto3.resource("dynamodb")
  table = dynamodb.Table(table_name)

  seen_ids = set()
  inserted = 0

  for cuisine in cuisines:
    for index in range(count_per_cuisine):
      business = _mock_business(cuisine, location, index)
      business_id = business.get("id")
      if not business_id or business_id in seen_ids:
        continue
      seen_ids.add(business_id)

      address = ", ".join(business.get("location", {}).get("display_address", []))
      coords = business.get("coordinates", {})
      item = {
        "business_id": business_id,
        "name": business.get("name"),
        "address": address,
        "coordinates": {
          "latitude": _to_decimal(coords.get("latitude")),
          "longitude": _to_decimal(coords.get("longitude")),
        },
        "number_of_reviews": _to_decimal(business.get("review_count")),
        "rating": _to_decimal(business.get("rating")),
        "zip_code": business.get("location", {}).get("zip_code"),
        "cuisine": cuisine,
        "insertedAtTimestamp": datetime.now(timezone.utc).isoformat(),
      }
      table.put_item(Item=item)
      inserted += 1

  print(f"Inserted {inserted} restaurants.")


if __name__ == "__main__":
  main()
