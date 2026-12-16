# Fluent Life (流利生活) — Asset & Audio Licenses

## Visual & UI Vector Art (Original / Project-Authored)
- **World Props, Mahjong Tiles (1–5), Handheld Dictaphone & Finale Clues (`assets/case_01/*.svg`)**:
  - Original vector art created in Penpot (`Fluent Life — Main Character Rig` -> `Case 01 Vertical Slice`), zero baked text.
  - Files: `prop_handheld_dictaphone.svg`, `prop_apt402_door.svg`, `prop_mahjong_park_table.svg`, `prop_cainiao_counter.svg`, `prop_watch_key_receipt.svg`, `mj_tile_1.svg`–`mj_tile_5.svg`, `ui_dictaphone_panel.svg`, `caseboard_cork_bg.svg`, `clue_thumb_tape.svg`, `clue_thumb_402.svg`.
- **Interactive Rim-Glow Shader (`shaders/interactive_highlight.gdshader`)**:
  - Original Godot CanvasItem shader.

## Spoken Mandarin Audio (`assets/audio/case_01/`)
Generated via Microsoft Azure Neural Text-to-Speech (`edge-tts`) with pitch-preserving `ffmpeg` (`atempo=0.75`) slow variants and synthesized wooden knocks (`knock_3x`):
- `tape_402_knock_count.mp3`, `tape_402_knock_count_slow.mp3` (`zh-CN-YunjianNeural`, `--rate=-18%`)
- `wang_hai.mp3`, `wang_recast_nihao.mp3`, `wang_shi.mp3`, `wang_bushi.mp3`, `wang_count_1_to_5.mp3` (`zh-CN-XiaoxiaoNeural`)
- `wang_baibai.mp3` (`zh-CN-XiaoyiNeural`)
- `clerk_code_52143.mp3`, `clerk_code_52143_slow.mp3` (`zh-CN-YunxiNeural`, `--rate=-18%`)
- Individual vocabulary pronunciations: `w_hai.mp3`, `w_baibai.mp3`, `w_shi.mp3`, `w_bushi.mp3`, `w_yi.mp3`, `w_er.mp3`, `w_san.mp3`, `w_si.mp3`, `w_wu.mp3` (plus full 54-word Case #01 pronunciation set).

## Character Voice Bank (`assets/audio/voices/`)
Generated via `edge-tts` (distinct English neural voices per NPC for the English-first spine, plus Mandarin `zh-CN-YunjianNeural` for Old Zhou's Dictaphone mystery tape) with `ffmpeg` pitch/tempo processing (`atempo=0.75` for slow Dictaphone playback and synthesized knocks):
- `tape_402_master.mp3`, `tape_402_master_slow.mp3` (Old Zhou Dictaphone Tape — Mandarin `zh-CN-YunjianNeural`, pitched down)
- `zhou_strongbox_hint.mp3` (Old Zhou — `en-GB-ThomasNeural`)
- `wang_intro_sublet.mp3`, `wang_teach_greetings.mp3`, `wang_teach_yesno.mp3`, `wang_teach_numbers_1_10.mp3`, `wang_tea_q1.mp3`, `wang_tea_q2.mp3`, `wang_tea_q3.mp3`, `wang_followup_zhou.mp3`, `wang_recast_english.mp3` (Auntie Wang — `en-US-AvaNeural`)
- `xiaobao_greet_teach.mp3`, `xiaobao_nervous_followup.mp3`, `xiaobao_parcel_intro.mp3` (Courier Xiao Bao — `en-US-AndrewNeural`), plus `xiaobao_code_52143.mp3` (Mandarin 5-digit code puzzle audio)
- `chen_camel_coat.mp3`, `chen_followup.mp3` (Mr. Chen — `en-GB-RyanNeural`)
- `linhao_cafe_welcome.mp3` (Lin Hao — `en-US-BrianNeural`), `uncle_wu_baozi.mp3` (Uncle Wu — `en-AU-WilliamNeural`), `vendor_hello.mp3` (`en-US-ChristopherNeural`), `neighbor_warm_female.mp3` (`en-GB-SoniaNeural`)

## Fonts (`assets/fonts/`)
- `NotoSansSC-Regular.ttf` — Google Noto Sans Simplified Chinese (SIL Open Font License 1.1), bundled for Web/HTML5 CJK & Pinyin glyph rendering.
