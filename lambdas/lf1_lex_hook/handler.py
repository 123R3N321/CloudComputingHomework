import json
import os
import random

import boto3

SLOT_ORDER = ["Location", "Cuisine", "DiningTime", "NumberOfPeople", "Email"]
SUPPORTED_LOCATION = "manhattan"


def _get_slot_value(slots, name):
  slot = slots.get(name) if slots else None
  if not slot:
    return None
  value = slot.get("value")
  if not value:
    return None
  return value.get("interpretedValue") or value.get("originalValue")


def _set_slot_value(slots, name, value):
  slots[name] = {
    "value": {
      "originalValue": value,
      "interpretedValue": value,
      "resolvedValues": [value],
    }
  }


def _extract_email(text):
  if not text:
    return None
  text = text.strip()
  if "@" not in text or "." not in text:
    return None
  return text


def _is_negative(text):
  if not text:
    return False
  normalized = text.strip().lower()
  return normalized in {"no", "nope", "nah", "not now", "dont", "don't"}


def _is_affirmative(text):
  if not text:
    return False
  normalized = text.strip().lower()
  return normalized in {"yes", "yeah", "yep", "sure", "ok", "okay", "please"}


def _message(text):
  return {"contentType": "PlainText", "content": text}


def _elicit_slot(session_state, slot_name, text):
  session_state["dialogAction"] = {"type": "ElicitSlot", "slotToElicit": slot_name}
  return {"sessionState": session_state, "messages": [_message(text)]}


def _close(session_state, text):
  session_state["dialogAction"] = {"type": "Close"}
  session_state["intent"]["state"] = "Fulfilled"
  return {"sessionState": session_state, "messages": [_message(text)]}


def _ensure_session_attributes(session_state):
  attrs = session_state.get("sessionAttributes")
  if attrs is None:
    attrs = {}
    session_state["sessionAttributes"] = attrs
  return attrs


def _send_request_to_sqs(request_payload):
  queue_url = os.environ["SQS_QUEUE_URL"]
  sqs = boto3.client("sqs")
  sqs.send_message(QueueUrl=queue_url, MessageBody=json.dumps(request_payload))


def _fetch_restaurants(table_name, cuisine, sample_size=3):
  dynamodb = boto3.resource("dynamodb")
  table = dynamodb.Table(table_name)
  normalized = cuisine.strip() if cuisine else ""
  variants = {normalized, normalized.lower(), normalized.title(), normalized.upper()}
  variants.discard("")
  if not variants:
    return []

  filter_expr = None
  for variant in variants:
    expr = boto3.dynamodb.conditions.Attr("cuisine").eq(variant)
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


def _format_suggestions(restaurants, cuisine, party_size, dining_time):
  if not restaurants:
    return "Sorry, I couldn't find any matching restaurants right now."
  lines = [
    f"Here are my {cuisine} suggestions for {party_size} people at {dining_time}:"
  ]
  for idx, restaurant in enumerate(restaurants, start=1):
    name = restaurant.get("name", "Unknown")
    address = restaurant.get("address", "Unknown address")
    lines.append(f"{idx}. {name}, located at {address}")
  return " ".join(lines)


def lambda_handler(event, context):
  session_state = event.get("sessionState", {})
  intent = session_state.get("intent", {})
  intent_name = intent.get("name")

  if intent_name == "GreetingIntent":
    return _close(session_state, "Hi there, how can I help?")

  if intent_name == "ThankYouIntent":
    return _close(session_state, "You’re welcome.")

  if intent_name != "DiningSuggestionsIntent":
    return _close(session_state, "Sorry, I can’t help with that request.")

  slots = intent.get("slots", {})
  session_attrs = _ensure_session_attributes(session_state)

  location = _get_slot_value(slots, "Location")
  if location and location.lower() != SUPPORTED_LOCATION:
    slots["Location"] = None
    return _elicit_slot(session_state, "Location",
                        "Sorry, I can only support Manhattan. Please enter a valid location.")

  non_email_slots = ["Location", "Cuisine", "DiningTime", "NumberOfPeople"]
  if all(_get_slot_value(slots, slot_name) for slot_name in non_email_slots):
    transcript = event.get("inputTranscript")
    email = _extract_email(transcript) if not _get_slot_value(slots, "Email") else _get_slot_value(slots, "Email")
    if email:
      _set_slot_value(slots, "Email", email)
      intent["slots"] = slots
    elif _is_negative(transcript):
      payload = {
        "location": location,
        "cuisine": _get_slot_value(slots, "Cuisine"),
        "dining_time": _get_slot_value(slots, "DiningTime"),
        "party_size": _get_slot_value(slots, "NumberOfPeople"),
        "email": None,
      }
      table_name = os.environ.get("DYNAMODB_TABLE_NAME", "yelp-restaurants")
      restaurants = _fetch_restaurants(table_name, payload["cuisine"])
      suggestions = _format_suggestions(
        restaurants,
        payload["cuisine"],
        payload["party_size"],
        payload["dining_time"],
      )
      return _close(
        session_state,
        f"Here are your suggestions: {suggestions} Let me know if you want another search."
      )
    elif _is_affirmative(transcript):
      return _elicit_slot(session_state, "Email", "What email should I send the suggestions to?")

  for slot_name in SLOT_ORDER:
    if slot_name == "Email" and not _get_slot_value(slots, "Email"):
      email = _extract_email(event.get("inputTranscript"))
      if email:
        _set_slot_value(slots, "Email", email)
        intent["slots"] = slots
        continue
    if not _get_slot_value(slots, slot_name):
      reprompt_key = f"reprompt_{slot_name}"
      reprompted = session_attrs.get(reprompt_key) == "true"
      prompt_map = {
        "Location": "What city or area are you looking to dine in?",
        "Cuisine": "What cuisine would you like to try?",
        "DiningTime": "What time would you like to dine?",
        "NumberOfPeople": "How many people are in your party?",
        "Email": "What email should I send the suggestions to?",
      }
      if reprompted:
        if slot_name == "Cuisine":
          prompt_map["Cuisine"] = (
            "I didn’t catch a valid cuisine. Please provide another cuisine type."
          )
        if slot_name == "DiningTime":
          prompt_map["DiningTime"] = (
            "I didn’t catch a valid time. Please provide a different time."
          )
      session_attrs[reprompt_key] = "true"
      return _elicit_slot(session_state, slot_name, prompt_map[slot_name])

  payload = {
    "location": location,
    "cuisine": _get_slot_value(slots, "Cuisine"),
    "dining_time": _get_slot_value(slots, "DiningTime"),
    "party_size": _get_slot_value(slots, "NumberOfPeople"),
    "email": _get_slot_value(slots, "Email"),
  }
  if payload["email"]:
    _send_request_to_sqs(payload)

  table_name = os.environ.get("DYNAMODB_TABLE_NAME", "yelp-restaurants")
  restaurants = _fetch_restaurants(table_name, payload["cuisine"])
  suggestions = _format_suggestions(
    restaurants,
    payload["cuisine"],
    payload["party_size"],
    payload["dining_time"],
  )
  if payload["email"]:
    return _close(
      session_state,
      f"You’re all set. {suggestions} I will also email you shortly!"
    )
  return _elicit_slot(
    session_state,
    "Email",
    f"{suggestions} Would you like me to email these suggestions?"
  )
