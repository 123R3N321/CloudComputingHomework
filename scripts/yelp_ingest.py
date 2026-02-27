import argparse
import json
import os
import random
import string
import time
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from decimal import Decimal

import boto3


DEFAULT_CUISINES = ["Chinese", "Italian", "Japanese", "Mexican", "Thai"]
DEFAULT_COUNT_PER_CUISINE = 200
YELP_API_URL = "https://api.yelp.com/v3/businesses/search"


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


def _yelp_request(api_key, params):
  query = urllib.parse.urlencode(params)
  url = f"{YELP_API_URL}?{query}"
  req = urllib.request.Request(url)
  req.add_header("Authorization", f"Bearer {api_key}")
  with urllib.request.urlopen(req, timeout=10) as resp:
    return json.loads(resp.read().decode("utf-8"))


def _to_decimal(value):
  return Decimal(str(value)) if value is not None else None


def _clear_table(table):
  scan = table.scan(ProjectionExpression="business_id")
  items = scan.get("Items", [])
  while "LastEvaluatedKey" in scan:
    scan = table.scan(
      ProjectionExpression="business_id",
      ExclusiveStartKey=scan["LastEvaluatedKey"],
    )
    items.extend(scan.get("Items", []))

  with table.batch_writer() as batch:
    for item in items:
      batch.delete_item(Key={"business_id": item["business_id"]})


def _insert_from_yelp(table, api_key, cuisines, location):
  seen_ids = set()
  inserted = 0

  for cuisine in cuisines:
    for offset in range(0, 200, 50):
      params = {
        "term": f"{cuisine} restaurants",
        "location": location,
        "limit": 50,
        "offset": offset,
      }
      payload = _yelp_request(api_key, params)
      businesses = payload.get("businesses", [])
      for business in businesses:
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
      time.sleep(0.2)

  return inserted


def _insert_mock(table, cuisines, location, count_per_cuisine):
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

  return inserted


def main():
  parser = argparse.ArgumentParser(description="Populate DynamoDB with Yelp data.")
  parser.add_argument("--clear", action="store_true", help="Clear existing table data first.")
  args = parser.parse_args()

  api_key = os.environ.get("YELP_API_KEY")
  table_name = os.environ.get("DYNAMODB_TABLE_NAME", "yelp-restaurants")
  location = os.environ.get("YELP_LOCATION", "Manhattan")
  cuisines = os.environ.get("CUISINES")
  cuisines = [c.strip() for c in cuisines.split(",")] if cuisines else DEFAULT_CUISINES
  count_per_cuisine = int(os.environ.get("COUNT_PER_CUISINE", DEFAULT_COUNT_PER_CUISINE))

  dynamodb = boto3.resource("dynamodb")
  table = dynamodb.Table(table_name)

  if args.clear:
    _clear_table(table)

  if api_key:
    inserted = _insert_from_yelp(table, api_key, cuisines, location)
    source = "Yelp API"
  else:
    inserted = _insert_mock(table, cuisines, location, count_per_cuisine)
    source = "mock data"

  print(f"Inserted {inserted} restaurants from {source}.")


if __name__ == "__main__":
  main()
