#!/bin/bash
set -euo pipefail

# Applies only the listed Hex settings; every other setting keeps its value.
# Keys and values: `hex settings list`.

if ! command -v hex >/dev/null; then
  echo "hex-settings: hex is not on PATH. Run 'brew bundle' and then 'chezmoi apply'." >&2
  exit 1
fi

hex settings apply - <<JSON
{
  "dictation_hotkey": "option+command",
  "paste_last_hotkey": "control+h",
  "shortcut_mode": "hold",
  "double_tap_lock": true,
  "transcription.model": "parakeet_v3",
  "transcription.language": "en",
  "clean_up_what_i_say": true,
  "learn_from_corrections": true,
  "screen_vocabulary": true,
  "avoid_bluetooth_microphone": true,
  "history_retention": "month",
  "indicator_position": "top",
  "sound_theme": "soft",
  "sound_effect_volume": 0.15,
  "labs.tech_words": true,
  "labs.filler_words": true,
  "labs.spoken_formatting": true,
  "labs.parakeet_ultra": true,
  "labs.benchmark_details": true,
  "labs.live_text": true,
  "labs.keep_recordings": true,

  "labs.dictation_style": true,
  "labs.dictation_style_choice": "polished",
  "labs.prompt_rewrite": true,
  "labs.modes_editor": true,
  "dictation_processing.modes": [
    {
      "name": "Coding",
      "applications": [],
      "browser_hosts": [],
      "replacements": [],
      "transformations": [],
      "prompt_rewrite": true
    }
  ],
  "labs.more_dictation_shortcuts": true,
  "labs.shortcut_picks_mode": true,
  "extra_dictation_hotkeys": [
    {
      "binding": {
        "keys": [
          {"modifier": "option", "side": "any"},
          {"modifier": "shift", "side": "any"},
          {"modifier": "command", "side": "any"}
        ]
      },
      "mode": "hold",
      "dictation_mode": "Coding"
    }
  ],

  "capture.enabled": true,
  "capture.hotkey": "option+shift+s",
  "capture.transcriber": "parakeet",

  "screenshots.hotkey": "shift+command+4",
  "screenshots.record_hotkey": "shift+command+5",

  "meetings.enabled": true,
  "meetings.hotkey": "option+command+m",
  "labs.meeting_shortcut": true,
  "meetings.default_policy": "ask",
  "meetings.retention": "month",
  "meetings.calendar.lead_minutes": 1,
  "meetings.speaker_names": true,
  "meetings.live_chapters": true,
  "meetings.summaries": "mac",
  "meetings.output_folder": "$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents/Work Vault/Meetings",
  "meetings.export.descriptive_filenames": true,
  "labs.meeting_tags": true,

  "labs.speaker_diarization": true,
  "labs.meeting_retranscribe": true,
  "labs.meeting_microphone_mute": true,
  "labs.stop_any_call_recording": true,
  "labs.hide_meeting_menu_bar_timer": true
}
JSON
