import base64
import json
import os

import boto3


def _response(status_code, body):
  return {
    "statusCode": status_code,
    "headers": {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Headers": "Content-Type,Authorization",
      "Access-Control-Allow-Methods": "OPTIONS,POST",
    },
    "body": json.dumps(body),
  }


def _extract_message(payload):
  try:
    messages = payload.get("messages", [])
    if not messages:
      return None
    message = messages[0].get("unstructured", {}).get("text")
    return message
  except AttributeError:
    return None


def lambda_handler(event, context):
  body = event.get("body", "")
  if event.get("isBase64Encoded"):
    body = base64.b64decode(body).decode("utf-8")

  try:
    payload = json.loads(body) if body else {}
  except json.JSONDecodeError:
    payload = {}

  text = _extract_message(payload)
  if not text:
    return _response(400, {
      "messages": [{
        "type": "unstructured",
        "unstructured": {"text": "Missing message text."}
      }]
    })

  client = boto3.client("lexv2-runtime")
  try:
    lex_response = client.recognize_text(
      botId=os.environ["LEX_BOT_ID"],
      botAliasId=os.environ["LEX_BOT_ALIAS_ID"],
      localeId=os.environ.get("LEX_LOCALE", "en_US"),
      sessionId=context.aws_request_id,
      text=text,
    )
    lex_messages = lex_response.get("messages", [])
    if not lex_messages:
      raise ValueError("Empty Lex response")

    out_messages = [
      {
        "type": "unstructured",
        "unstructured": {"text": message.get("content", "")},
      }
      for message in lex_messages
    ]
  except Exception:
    out_messages = [{
      "type": "unstructured",
      "unstructured": {"text": "I’m still under development. Please come back later."},
    }]

  return _response(200, {"messages": out_messages})
