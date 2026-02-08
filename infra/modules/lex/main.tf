resource "aws_lexv2models_bot" "bot" {
  name                        = var.bot_name
  role_arn                    = aws_iam_role.lex_role.arn
  data_privacy {
    child_directed = var.child_directed
  }
  idle_session_ttl_in_seconds = 300
}

resource "aws_iam_role" "lex_role" {
  name = "${var.bot_name}-lex-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lexv2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_lexv2models_bot_locale" "locale" {
  bot_id                        = aws_lexv2models_bot.bot.id
  bot_version                   = "DRAFT"
  locale_id                     = var.locale
  nlu_intent_confidence_threshold = 0.4

  voice_settings {
    voice_id = "Joanna"
  }
}

resource "aws_lexv2models_intent" "greeting" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "GreetingIntent"
  sample_utterances {
    utterance = "Hello"
  }
  sample_utterances {
    utterance = "Hi"
  }
  initial_response_setting {
    code_hook {
      enable_code_hook_invocation = true
    }
  }
}

resource "aws_lexv2models_intent" "thankyou" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "ThankYouIntent"
  sample_utterances {
    utterance = "Thank you"
  }
  sample_utterances {
    utterance = "Thanks"
  }
  initial_response_setting {
    code_hook {
      enable_code_hook_invocation = true
    }
  }
}

resource "aws_lexv2models_intent" "dining" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "DiningSuggestionsIntent"
  sample_utterances {
    utterance = "I need some restaurant suggestions"
  }
  sample_utterances {
    utterance = "Find me a place to eat"
  }
  initial_response_setting {
    code_hook {
      enable_code_hook_invocation = true
    }
  }
}

resource "aws_lexv2models_slot" "location" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  intent_id   = aws_lexv2models_intent.dining.intent_id
  name        = "Location"
  slot_type_id = var.slot_type_ids["location"]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries = 2
      message_groups {
        message {
          plain_text_message {
            value = "What city or area are you looking to dine in?"
          }
        }
      }
    }
  }
}

resource "aws_lexv2models_slot" "cuisine" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  intent_id   = aws_lexv2models_intent.dining.intent_id
  name        = "Cuisine"
  slot_type_id = var.slot_type_ids["cuisine"]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries = 2
      message_groups {
        message {
          plain_text_message {
            value = "What cuisine would you like to try?"
          }
        }
      }
    }
  }
}

resource "aws_lexv2models_slot" "dining_time" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  intent_id   = aws_lexv2models_intent.dining.intent_id
  name        = "DiningTime"
  slot_type_id = var.slot_type_ids["dining_time"]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries = 2
      message_groups {
        message {
          plain_text_message {
            value = "What time would you like to dine?"
          }
        }
      }
    }
  }
}

resource "aws_lexv2models_slot" "party_size" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  intent_id   = aws_lexv2models_intent.dining.intent_id
  name        = "NumberOfPeople"
  slot_type_id = var.slot_type_ids["party_size"]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries = 2
      message_groups {
        message {
          plain_text_message {
            value = "How many people are in your party?"
          }
        }
      }
    }
  }
}

resource "aws_lexv2models_slot" "email" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  intent_id   = aws_lexv2models_intent.dining.intent_id
  name        = "Email"
  slot_type_id = var.slot_type_ids["email"]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries = 2
      message_groups {
        message {
          plain_text_message {
            value = "What email should I send the suggestions to?"
          }
        }
      }
    }
  }
}

resource "aws_lexv2models_bot_version" "version" {
  bot_id = aws_lexv2models_bot.bot.id
  locale_specification = {
    (var.locale) = {
      source_bot_version = "DRAFT"
    }
  }
}

resource "aws_lexv2models_bot_alias" "alias" {
  bot_id          = aws_lexv2models_bot.bot.id
  bot_alias_name  = "prod"
  bot_version     = aws_lexv2models_bot_version.version.bot_version
  bot_alias_locale_settings {
    locale_id = var.locale
    bot_alias_locale_setting {
      enabled = true
      code_hook_specification {
        lambda_code_hook {
          lambda_arn = var.lambda_hook_arn
          code_hook_interface_version = "1.0"
        }
      }
    }
  }
}
