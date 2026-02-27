import json
import os
import random

import boto3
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
  response = table.scan(
    FilterExpression=Attr("cuisine").eq(cuisine)
  )
  items = response.get("Items", [])
  while "LastEvaluatedKey" in response and len(items) < 200:
    response = table.scan(
      ExclusiveStartKey=response["LastEvaluatedKey"],
      FilterExpression=Attr("cuisine").eq(cuisine)
    )
    items.extend(response.get("Items", []))

  if not items:
    return []
  sample_size = min(sample_size, len(items))
  return random.sample(items, sample_size)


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

    restaurants = _fetch_restaurants_from_dynamodb(table_name, cuisine)

    body = _format_suggestions(restaurants, cuisine, party_size, dining_time)
    _send_email(email, "Your Dining Concierge Suggestions", body)
    _delete_sqs_message(queue_url, receipt_handle)
    return {"status": "processed", "count": len(restaurants)}
  except Exception as exc:
    return {"status": "error", "message": str(exc)}
