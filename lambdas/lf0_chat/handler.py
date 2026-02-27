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


def _extract_session_id(payload, fallback):
  try:
    messages = payload.get("messages", [])
    if not messages:
      return fallback
    session_id = messages[0].get("unstructured", {}).get("id")
    return session_id or fallback
  except AttributeError:
    return fallback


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

  session_id = _extract_session_id(payload, context.aws_request_id)

  client = boto3.client("lexv2-runtime")
  try:
    lex_response = client.recognize_text(
      botId=os.environ["LEX_BOT_ID"],
      botAliasId=os.environ["LEX_BOT_ALIAS_ID"],
      localeId=os.environ.get("LEX_LOCALE", "en_US"),
      sessionId=session_id,
      text=text,
    )
    dialog_action = lex_response.get("sessionState", {}).get("dialogAction", {})
    intent = lex_response.get("sessionState", {}).get("intent", {})
    print(json.dumps({
      "sessionId": session_id,
      "input": text,
      "intent": intent.get("name"),
      "dialogAction": dialog_action.get("type"),
      "slotToElicit": dialog_action.get("slotToElicit"),
      "messagesCount": len(lex_response.get("messages", []) or []),
    }))
    lex_messages = lex_response.get("messages", []) or []
    if not lex_messages:
      intent_name = intent.get("name") if isinstance(intent, dict) else None
      slot_to_elicit = dialog_action.get("slotToElicit")
      slot_prompt_map = {
        "Location": "What city or area are you looking to dine in?",
        "Cuisine": "What cuisine would you like to try?",
        "DiningTime": "What time would you like to dine?",
        "NumberOfPeople": "How many people are in your party?",
        "Email": "What email should I send the suggestions to?",
      }
      if intent_name == "FallbackIntent":
        text_reply = (
          "Sorry, I didn’t get that. You can say: "
          "'I need some restaurant suggestions' or 'Find me a place to eat.'"
        )
      elif slot_to_elicit in slot_prompt_map:
        text_reply = slot_prompt_map[slot_to_elicit]
      else:
        text_reply = "Sorry, I didn’t get that. Please try again."
      lex_messages = [{"content": text_reply}]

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
