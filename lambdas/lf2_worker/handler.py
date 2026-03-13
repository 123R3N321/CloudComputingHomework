import json
import os
import random

import boto3
import urllib3
from botocore.auth import SigV4Auth
from botocore.awsrequest import AWSRequest
from botocore.session import get_session
from boto3.dynamodb.conditions import Attr


def _get_sqs_message(queue_url):
  sqs = boto3.client("sqs")
  resp = sqs.receive_message(
    QueueUrl=queue_url,
    MaxNumberOfMessages=1,
    WaitTimeSeconds=0,
  )
  messages = resp.get("Messages", [])
  return messages[0] if messages else None


def _delete_sqs_message(queue_url, receipt_handle):
  sqs = boto3.client("sqs")
  sqs.delete_message(QueueUrl=queue_url, ReceiptHandle=receipt_handle)


def _fetch_restaurants_from_dynamodb(table_name, cuisine, sample_size=3):
  dynamodb = boto3.resource("dynamodb")
  table = dynamodb.Table(table_name)
  normalized = cuisine.strip() if cuisine else ""
  variants = {normalized, normalized.lower(), normalized.title(), normalized.upper()}
  variants.discard("")
  if not variants:
    return []

  filter_expr = None
  for variant in variants:
    expr = Attr("cuisine").eq(variant)
    filter_expr = expr if filter_expr is None else filter_expr | expr

  response = table.scan(FilterExpression=filter_expr)
  items = response.get("Items", [])
  while "LastEvaluatedKey" in response and len(items) < 200:
    response = table.scan(
      ExclusiveStartKey=response["LastEvaluatedKey"],
      FilterExpression=filter_expr
    )
    items.extend(response.get("Items", []))

  if not items:
    return []
  sample_size = min(sample_size, len(items))
  return random.sample(items, sample_size)


def _fetch_restaurants_by_ids(table_name, business_ids):
  if not business_ids:
    return []
  dynamodb = boto3.resource("dynamodb")
  keys = [{"business_id": business_id} for business_id in business_ids]
  response = dynamodb.batch_get_item(
    RequestItems={table_name: {"Keys": keys}}
  )
  items = response.get("Responses", {}).get(table_name, [])
  unprocessed = response.get("UnprocessedKeys", {})
  while unprocessed:
    response = dynamodb.batch_get_item(RequestItems=unprocessed)
    items.extend(response.get("Responses", {}).get(table_name, []))
    unprocessed = response.get("UnprocessedKeys", {})
  return items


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


def _opensearch_search(endpoint, index_name, cuisine, sample_size, region):
  query = {
    "size": sample_size,
    "query": {
      "function_score": {
        "query": {"match": {"cuisine": cuisine}},
        "random_score": {}
      }
    }
  }
  endpoint = _normalize_endpoint(endpoint)
  url = f"{endpoint.rstrip('/')}/{index_name}/_search"
  body = json.dumps(query)
  signed = _sign_request("GET", url, body, region)
  http = urllib3.PoolManager()
  response = http.request(
    "GET",
    url,
    body=body,
    headers=dict(signed.headers),
    timeout=10.0
  )
  if response.status >= 300:
    raise RuntimeError(f"OpenSearch error: {response.status}")
  payload = json.loads(response.data.decode("utf-8"))
  hits = payload.get("hits", {}).get("hits", [])
  business_ids = []
  for hit in hits:
    source = hit.get("_source", {})
    business_id = source.get("business_id") or source.get("restaurant_id")
    if business_id:
      business_ids.append(business_id)
  return business_ids


def _fetch_restaurants_from_opensearch(endpoint, index_name, cuisine, sample_size, region, table_name):
  business_ids = _opensearch_search(endpoint, index_name, cuisine, sample_size, region)
  return _fetch_restaurants_by_ids(table_name, business_ids)


def _format_suggestions(restaurants, cuisine, party_size, dining_time):
  if not restaurants:
    return "Sorry, I couldn't find any matching restaurants right now."
  lines = [
    f"Hello! Here are my {cuisine} restaurant suggestions for {party_size} people at {dining_time}:"
  ]
  for idx, restaurant in enumerate(restaurants, start=1):
    name = restaurant.get("name", "Unknown")
    address = restaurant.get("address", "Unknown address")
    lines.append(f"{idx}. {name}, located at {address}")
  lines.append("Enjoy your meal!")
  return "\n".join(lines)


def _send_email(recipient, subject, body):
  ses = boto3.client("ses")
  ses.send_email(
    Source=os.environ["SES_EMAIL_IDENTITY"],
    Destination={"ToAddresses": [recipient]},
    Message={
      "Subject": {"Data": subject},
      "Body": {"Text": {"Data": body}},
    },
  )


def lambda_handler(event, context):
  queue_url = os.environ["SQS_QUEUE_URL"]
  message = _get_sqs_message(queue_url)
  if not message:
    return {"status": "no_messages"}

  receipt_handle = message["ReceiptHandle"]
  try:
    payload = json.loads(message["Body"])
    cuisine = payload.get("cuisine")
    email = payload.get("email")
    party_size = payload.get("party_size")
    dining_time = payload.get("dining_time")

    table_name = os.environ["DYNAMODB_TABLE_NAME"]
    endpoint = os.environ.get("OPENSEARCH_ENDPOINT", "").strip()
    index_name = os.environ.get("OPENSEARCH_INDEX", "restaurants").strip()
    region = os.environ.get("AWS_REGION", "us-east-1")

    restaurants = []
    if endpoint:
      try:
        restaurants = _fetch_restaurants_from_opensearch(
          endpoint,
          index_name,
          cuisine,
          3,
          region,
          table_name
        )
      except Exception:
        restaurants = []

    if not restaurants:
      restaurants = _fetch_restaurants_from_dynamodb(table_name, cuisine)

    body = _format_suggestions(restaurants, cuisine, party_size, dining_time)
    _send_email(email, "Your Dining Concierge Suggestions", body)
    _delete_sqs_message(queue_url, receipt_handle)
    return {"status": "processed", "count": len(restaurants)}
  except Exception as exc:
    return {"status": "error", "message": str(exc)}
