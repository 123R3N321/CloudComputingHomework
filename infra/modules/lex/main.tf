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
  bot_id                          = aws_lexv2models_bot.bot.id
  bot_version                     = "DRAFT"
  locale_id                       = var.locale
  n_lu_intent_confidence_threshold = 0.4

  voice_settings {
    voice_id = "Joanna"
  }
}

resource "aws_lexv2models_intent" "greeting" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "GreetingIntent"
  depends_on  = [aws_lexv2models_bot_locale.locale]
  sample_utterance {
    utterance = "Hello"
  }
  sample_utterance {
    utterance = "Hi"
  }
  dialog_code_hook {
    enabled = true
  }
}

resource "aws_lexv2models_intent" "thankyou" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "ThankYouIntent"
  depends_on  = [aws_lexv2models_bot_locale.locale]
  sample_utterance {
    utterance = "Thank you"
  }
  sample_utterance {
    utterance = "Thanks"
  }
  dialog_code_hook {
    enabled = true
  }
}

resource "aws_lexv2models_intent" "dining" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "DiningSuggestionsIntent"
  depends_on  = [aws_lexv2models_bot_locale.locale]
  sample_utterance {
    utterance = "I need some restaurant suggestions"
  }
  sample_utterance {
    utterance = "Find me a place to eat"
  }
  dialog_code_hook {
    enabled = true
  }
}

resource "aws_lexv2models_slot_type" "location" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "LocationType"
  depends_on  = [aws_lexv2models_bot_locale.locale]

  value_selection_setting {
    resolution_strategy = "OriginalValue"
  }

  slot_type_values {
    sample_value { value = "Manhattan" }
  }
  slot_type_values {
    sample_value { value = "New York" }
  }
}

resource "aws_lexv2models_slot_type" "cuisine" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "CuisineType"
  depends_on  = [aws_lexv2models_bot_locale.locale]

  value_selection_setting {
    resolution_strategy = "OriginalValue"
  }

  slot_type_values {
    sample_value { value = "Chinese" }
  }
  slot_type_values {
    sample_value { value = "Italian" }
  }
  slot_type_values {
    sample_value { value = "Japanese" }
  }
  slot_type_values {
    sample_value { value = "Mexican" }
  }
  slot_type_values {
    sample_value { value = "Thai" }
  }
}

resource "aws_lexv2models_slot_type" "dining_time" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "DiningTimeType"
  depends_on  = [aws_lexv2models_bot_locale.locale]

  value_selection_setting {
    resolution_strategy = "OriginalValue"
  }

  slot_type_values {
    sample_value { value = "7 pm" }
  }
  slot_type_values {
    sample_value { value = "8:30 pm" }
  }
}

resource "aws_lexv2models_slot_type" "party_size" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "PartySizeType"
  depends_on  = [aws_lexv2models_bot_locale.locale]

  value_selection_setting {
    resolution_strategy = "OriginalValue"
  }

  slot_type_values {
    sample_value { value = "2" }
  }
  slot_type_values {
    sample_value { value = "4" }
  }
}

resource "aws_lexv2models_slot_type" "email" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  name        = "EmailType"
  depends_on  = [aws_lexv2models_bot_locale.locale]

  value_selection_setting {
    resolution_strategy = "OriginalValue"
  }

  slot_type_values {
    sample_value { value = "user@example.com" }
  }
  slot_type_values {
    sample_value { value = "test@example.com" }
  }
}

resource "aws_lexv2models_slot" "location" {
  bot_id      = aws_lexv2models_bot.bot.id
  bot_version = "DRAFT"
  locale_id   = var.locale
  intent_id   = aws_lexv2models_intent.dining.intent_id
  name        = "Location"
  slot_type_id = aws_lexv2models_slot_type.location.slot_type_id
  depends_on  = [
    aws_lexv2models_bot_locale.locale,
    aws_lexv2models_intent.dining,
    aws_lexv2models_slot_type.location
  ]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      allow_interrupt = true
      message_selection_strategy = "Random"
      max_retries = 2
      message_group {
        message {
          plain_text_message {
            value = "What city or area are you looking to dine in?"
          }
        }
      }
      prompt_attempts_specification {
        map_block_key = "Initial"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry1"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry2"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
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
  slot_type_id = aws_lexv2models_slot_type.cuisine.slot_type_id
  depends_on  = [
    aws_lexv2models_bot_locale.locale,
    aws_lexv2models_intent.dining,
    aws_lexv2models_slot_type.cuisine
  ]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      allow_interrupt = true
      message_selection_strategy = "Random"
      max_retries = 2
      message_group {
        message {
          plain_text_message {
            value = "What cuisine would you like to try?"
          }
        }
      }
      prompt_attempts_specification {
        map_block_key = "Initial"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry1"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry2"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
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
  slot_type_id = aws_lexv2models_slot_type.dining_time.slot_type_id
  depends_on  = [
    aws_lexv2models_bot_locale.locale,
    aws_lexv2models_intent.dining,
    aws_lexv2models_slot_type.dining_time
  ]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      allow_interrupt = true
      message_selection_strategy = "Random"
      max_retries = 2
      message_group {
        message {
          plain_text_message {
            value = "What time would you like to dine?"
          }
        }
      }
      prompt_attempts_specification {
        map_block_key = "Initial"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry1"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry2"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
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
  slot_type_id = aws_lexv2models_slot_type.party_size.slot_type_id
  depends_on  = [
    aws_lexv2models_bot_locale.locale,
    aws_lexv2models_intent.dining,
    aws_lexv2models_slot_type.party_size
  ]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      allow_interrupt = true
      message_selection_strategy = "Random"
      max_retries = 2
      message_group {
        message {
          plain_text_message {
            value = "How many people are in your party?"
          }
        }
      }
      prompt_attempts_specification {
        map_block_key = "Initial"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry1"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry2"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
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
  slot_type_id = aws_lexv2models_slot_type.email.slot_type_id
  depends_on  = [
    aws_lexv2models_bot_locale.locale,
    aws_lexv2models_intent.dining,
    aws_lexv2models_slot_type.email
  ]

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      allow_interrupt = true
      message_selection_strategy = "Random"
      max_retries = 2
      message_group {
        message {
          plain_text_message {
            value = "What email should I send the suggestions to?"
          }
        }
      }
      prompt_attempts_specification {
        map_block_key = "Initial"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry1"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
      prompt_attempts_specification {
        map_block_key = "Retry2"
        allow_interrupt = true
        allowed_input_types {
          allow_audio_input = true
          allow_dtmf_input  = true
        }
        audio_and_dtmf_input_specification {
          start_timeout_ms = 4000
          audio_specification {
            end_timeout_ms = 640
            max_length_ms  = 15000
          }
          dtmf_specification {
            deletion_character = "*"
            end_character      = "#"
            end_timeout_ms     = 5000
            max_length         = 513
          }
        }
        text_input_specification {
          start_timeout_ms = 30000
        }
      }
    }
  }
}

