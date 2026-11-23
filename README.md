# Post-It

A macOS post-it note app. Notes live in the menu bar, stay pinned on top of all apps, and render markdown in real time.

## Features

- Create, edit, and color post-it notes
- Default post-it colors (classic yellow, pink, mint, sky, lavender, peach, green, white)
- Custom color picker
- Image mode: PNG-style post-it with transparent background and pushpin
- Keep-on-top toggle
- Markdown rendering (headings, bold, italic, inline code, lists) — renders on Space or Enter
- Notes persist to `~/Library/Application Support/PostIt/notes.json`

## Build

```bash
./build.sh
```

This produces `PostIt.app` in the project root. Drag it to `/Applications`.

## Usage

- Click the note to edit (text turns into an editor)
- Press Space or Enter to render markdown and exit edit mode
- Menu bar icon: New Note, Note Color (defaults + custom), Image Mode toggle, Keep on Top toggle, Quit
- Notes remember their position, size, color, and image-mode state

## Requirements

- macOS 13+
- Xcode Command Line Tools (Swift 5.9+)
