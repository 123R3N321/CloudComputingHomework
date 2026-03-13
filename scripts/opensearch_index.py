import json
import os

import boto3
import urllib3
from botocore.auth import SigV4Auth
from botocore.awsrequest import AWSRequest
from botocore.session import get_session


def _sign_request(method, url, body, region, service="es"):
  session = get_session()
  credentials = session.get_credentials()
  request = AWSRequest(
    method=method,
    url=url,
    data=body,
    headers={"Content-Type": "application/json"}
  )
  SigV4Auth(credentials, service, region).add_auth(request)
  return request


def _normalize_endpoint(endpoint):
  if endpoint.startswith("http://") or endpoint.startswith("https://"):
    return endpoint
  return f"https://{endpoint}"


def _request(method, url, body, region):
  signed = _sign_request(method, url, body, region)
  http = urllib3.PoolManager()
  response = http.request(
    method,
    url,
    body=body,
    headers=dict(signed.headers),
    timeout=30.0
  )
  if response.status >= 300:
    raise RuntimeError(f"OpenSearch error: {response.status} {response.data.decode('utf-8')}")
  if response.data:
    return json.loads(response.data.decode("utf-8"))
  return {}


def _ensure_index(endpoint, index_name, region):
  endpoint = _normalize_endpoint(endpoint)
  url = f"{endpoint.rstrip('/')}/{index_name}"
  try:
    _request("GET", url, None, region)
  except RuntimeError:
    settings = {
      "settings": {
        "number_of_shards": 1,
        "number_of_replicas": 0
      },
      "mappings": {
        "properties": {
          "business_id": {"type": "keyword"},
          "cuisine": {"type": "keyword"}
        }
      }
    }
    _request("PUT", url, json.dumps(settings), region)


def _scan_dynamodb(table_name):
  dynamodb = boto3.resource("dynamodb")
  table = dynamodb.Table(table_name)
  response = table.scan(ProjectionExpression="business_id,cuisine")
  items = response.get("Items", [])
  while "LastEvaluatedKey" in response:
    response = table.scan(
      ProjectionExpression="business_id,cuisine",
      ExclusiveStartKey=response["LastEvaluatedKey"]
    )
    items.extend(response.get("Items", []))
  return items


def _bulk_index(endpoint, index_name, region, items):
  endpoint = _normalize_endpoint(endpoint)
  lines = []
  for item in items:
    business_id = item.get("business_id")
    cuisine = item.get("cuisine")
    if not business_id or not cuisine:
      continue
    lines.append(json.dumps({"index": {"_index": index_name, "_id": business_id}}))
    lines.append(json.dumps({"business_id": business_id, "cuisine": cuisine}))
  if not lines:
    return 0
  payload = "\n".join(lines) + "\n"
  url = f"{endpoint.rstrip('/')}/_bulk"
  result = _request("POST", url, payload, region)
  if result.get("errors"):
    raise RuntimeError("OpenSearch bulk index had errors.")
  return len(lines) // 2


def main():
  endpoint = os.environ.get("OPENSEARCH_ENDPOINT")
  if not endpoint:
    raise RuntimeError("Missing OPENSEARCH_ENDPOINT.")
  index_name = os.environ.get("OPENSEARCH_INDEX", "restaurants")
  table_name = os.environ.get("DYNAMODB_TABLE_NAME", "yelp-restaurants")
  region = os.environ.get("AWS_REGION", "us-east-1")

  _ensure_index(endpoint, index_name, region)
  items = _scan_dynamodb(table_name)
  count = _bulk_index(endpoint, index_name, region, items)
  print(f"Indexed {count} items into {index_name}.")


if __name__ == "__main__":
  main()
