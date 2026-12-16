import { Note, Notebook } from './Models';

/**
 * The default workspace mirrors the Joplin desktop capture that is the visual
 * target for this port:
 *
 *   Notebooks: Joplin Notes (8), Notes 3 (6), Notes 4 (5), Vault (14)
 *   Vault is selected and the "Joplin in Joplin" note is open.
 *   Tags: ideas 1, introduction 1, joplin 2, learning 1, productivity 1,
 *         tutorial 4, working 1, zettelkasten 1.
 *
 * Timestamps are local time. The Vault notes are one hour apart on
 * 15 December 2022 so the default Updated sort reproduces the captured order
 * and the selected note's header reads 15/12/2022 21:39.
 */
function at(year: number, month: number, day: number, hour: number, minute: number): number {
  return new Date(year, month - 1, day, hour, minute, 0, 0).getTime();
}

function makeNotebook(id: string, title: string, created: number): Notebook {
  return {
    id: id,
    title: title,
    parentId: '',
    createdAt: created,
    updatedAt: created
  };
}

function makeNote(
  id: string,
  title: string,
  body: string,
  notebookId: string,
  created: number,
  updated: number,
  isTodo: boolean = false,
  completed: boolean = false,
  tags: string[] = []
): Note {
  return {
    id: id,
    title: title,
    body: body,
    notebookId: notebookId,
    tags: tags,
    isTodo: isTodo,
    completed: completed,
    isPinned: false,
    createdAt: created,
    updatedAt: updated
  };
}

export function createSeedNotebooks(): Notebook[] {
  return [
    makeNotebook('nb_joplin_notes', 'Joplin Notes', at(2022, 11, 1, 9, 0)),
    makeNotebook('nb_notes_3', 'Notes 3', at(2022, 11, 1, 9, 5)),
    makeNotebook('nb_notes_4', 'Notes 4', at(2022, 11, 1, 9, 10)),
    makeNotebook('nb_vault', 'Vault', at(2022, 11, 1, 9, 15))
  ];
}

export function createSeedNotes(): Note[] {
  const notes: Note[] = [];

  // -------------------------------------------------------------------------
  // Vault (14 notes) — the list visible in the reference capture
  // -------------------------------------------------------------------------

  notes.push(makeNote(
    'note_joplin_in_joplin',
    'Joplin in Joplin',
    `## Joplin in Joplin
refers to: [What is joplin](:/note_what_is_joplin)
Also see [Joplin summary](:/note_joplin_summary)
See [Zettelkasten in Joplin](:/note_zettelkasten_in_joplin)

## What is Joplin

* Free Open Source notetaking app
* You will find more information here: https://www.joplinapp.org
* Available in all platforms including a terminal application
* UI has three panes (actually four panes)
* Allows github flavoured markdown
* Extensive plug in system so that if some feature is missing, you will likely to find a plug in to work and plugins are free, and you can even make your own plug in if you want

## Synchronicity

* Syncs via Dropbox but also other options
* Has Joplin cloud, inexpensive cloud hosting of Joplin files with some additional features like web page hosting and file storage; if you would like to support Joplin, consider upgrading to Joplin Cloud.`,
    'nb_vault',
    at(2022, 12, 15, 21, 20),
    at(2022, 12, 15, 21, 39),
    false,
    false,
    ['joplin', 'learning']
  ));

  notes.push(makeNote(
    'note_zettelkasten_in_joplin',
    'Zettelkasten in Joplin',
    `## Linking notes

Zettelkasten works best when notes are small and link to each other.

* Write one idea per note
* Link related notes with internal links
* Keep an index note for larger topics`,
    'nb_vault',
    at(2022, 12, 2, 10, 0),
    at(2022, 12, 15, 20, 39),
    false,
    false,
    ['zettelkasten']
  ));

  notes.push(makeNote(
    'note_neuro',
    'A functional neuroimaging investigation of creative cognition',
    `A short reading note about the neural correlates of creative thinking.

The interesting question is how memory, attention and flexible control interact when people generate new ideas.`,
    'nb_vault',
    at(2022, 11, 30, 9, 15),
    at(2022, 12, 15, 19, 39),
    false,
    false,
    ['productivity']
  ));

  notes.push(makeNote(
    'note_how_to_use_vim',
    'How to use vim',
    `## Basic movement

| Key | Action |
| --- | --- |
| h j k l | left / down / up / right |
| gg / G | top / bottom of the file |
| /text | search |

Press \`i\` to insert and \`Esc\` to return to normal mode.`,
    'nb_vault',
    at(2022, 11, 28, 14, 20),
    at(2022, 12, 15, 18, 39),
    false,
    false,
    ['working']
  ));

  notes.push(makeNote(
    'note_freeform_try',
    'Freeform try',
    `A quick space for unstructured thinking.

* What if the note list followed the active notebook?
* Keep the editor and preview side by side.
* Make the interface calm enough to write in for hours.`,
    'nb_vault',
    at(2022, 12, 3, 16, 5),
    at(2022, 12, 15, 17, 39),
    false,
    false,
    ['ideas']
  ));

  notes.push(makeNote(
    'note_joplin_summary',
    'Joplin summary',
    `Joplin is a free, open-source note-taking and to-do application. Notes are stored locally in Markdown and can be synchronised with different services.

* Local-first
* Markdown editor
* End-to-end encryption available for synchronisation`,
    'nb_vault',
    at(2022, 12, 4, 8, 30),
    at(2022, 12, 15, 16, 39),
    false,
    false,
    ['joplin']
  ));

  notes.push(makeNote(
    'note_cartoon',
    'Cartoon',
    `A note for the next cartoon idea.

The piano shop on the corner could make a good opening panel.`,
    'nb_vault',
    at(2022, 12, 5, 11, 45),
    at(2022, 12, 15, 15, 39)
  ));

  notes.push(makeNote(
    'note_shared',
    'Shared',
    `Notes shared with other people belong here.

Remember to check notebook permissions before sharing a link.`,
    'nb_vault',
    at(2022, 12, 6, 13, 10),
    at(2022, 12, 15, 14, 39)
  ));

  notes.push(makeNote(
    'note_joplin_review',
    'Joplin Review: Is This Notetaking App for You?',
    `## What I like

* It is open source
* Notes live on my device first
* Markdown is portable

## What to consider

Synchronisation adds moving parts, so read the privacy policy before choosing a target.`,
    'nb_vault',
    at(2022, 12, 7, 15, 25),
    at(2022, 12, 15, 13, 39)
  ));

  notes.push(makeNote(
    'note_welcome',
    '1. Welcome to Joplin!',
    `## Welcome

Joplin keeps all of your notes in a local database and optional synchronisation targets.

Use the notebooks on the left to organise notes, and add tags to make them easy to find.`,
    'nb_vault',
    at(2022, 12, 8, 9, 0),
    at(2022, 12, 15, 12, 39),
    false,
    false,
    ['introduction', 'tutorial']
  ));

  notes.push(makeNote(
    'note_import_export',
    '2. Importing and exporting notes',
    `Notes can be imported from Markdown folders or from a JEX archive.

To move your whole profile, export all notebooks to JEX and import that archive on the other device.`,
    'nb_vault',
    at(2022, 12, 8, 10, 10),
    at(2022, 12, 15, 11, 39),
    false,
    false,
    ['tutorial']
  ));

  notes.push(makeNote(
    'note_synchronising',
    '3. Synchronising your notes',
    `## Sync targets

Joplin can synchronise through Joplin Cloud, Dropbox, OneDrive, WebDAV or S3-compatible storage.

Enable end-to-end encryption before uploading private notes.`,
    'nb_vault',
    at(2022, 12, 8, 11, 20),
    at(2022, 12, 15, 10, 39),
    false,
    false,
    ['tutorial']
  ));

  notes.push(makeNote(
    'note_tips',
    '4. Tips',
    `* Press \`/\` for the command palette
* Use tags for cross-notebook topics
* Keep attachments small so synchronisation stays quick
* Back up your profile before large imports`,
    'nb_vault',
    at(2022, 12, 8, 12, 30),
    at(2022, 12, 15, 9, 39),
    false,
    false,
    ['tutorial']
  ));

  notes.push(makeNote(
    'note_privacy',
    '5. Joplin Privacy Policy',
    `Joplin is designed to be local-first. Your notes stay on this device unless you configure synchronisation.

Read the full policy at https://joplinapp.org/privacy/`,
    'nb_vault',
    at(2022, 12, 8, 13, 40),
    at(2022, 12, 15, 8, 39)
  ));

  // -------------------------------------------------------------------------
  // Joplin Notes (8)
  // -------------------------------------------------------------------------

  notes.push(makeNote(
    'note_getting_started',
    'Getting started',
    `A short checklist for a new workspace.

- [ ] Create your first notebook
- [ ] Write a note in Markdown
- [ ] Add a useful tag`,
    'nb_joplin_notes',
    at(2022, 12, 1, 9, 0),
    at(2022, 12, 10, 18, 0),
    true,
    false
  ));

  notes.push(makeNote(
    'note_markdown_cheatsheet',
    'Markdown cheatsheet',
    `## Text

**Bold**, *italic*, ~~strikethrough~~ and \`inline code\`.

## Lists

* Bullets
* More bullets

1. First
2. Second`,
    'nb_joplin_notes',
    at(2022, 12, 1, 10, 0),
    at(2022, 12, 10, 16, 0)
  ));

  notes.push(makeNote(
    'note_keyboard_shortcuts',
    'Keyboard shortcuts',
    `A few shortcuts worth remembering:

* New note
* Search
* Toggle the sidebar
* Focus the note list`,
    'nb_joplin_notes',
    at(2022, 12, 1, 11, 0),
    at(2022, 12, 10, 14, 0)
  ));

  notes.push(makeNote(
    'note_plugins_to_try',
    'Plugins to try',
    `* Table of contents
* Outline
* Calendar
* Quick links

Plugins are installed from the Joplin settings screen.`,
    'nb_joplin_notes',
    at(2022, 12, 1, 12, 0),
    at(2022, 12, 10, 12, 0)
  ));

  notes.push(makeNote(
    'note_sync_targets',
    'Sync targets',
    `| Target | Notes |
| --- | --- |
| Joplin Cloud | Hosted by the Joplin project |
| Dropbox | Simple to set up |
| WebDAV | Use your own server |
| S3 | Works with many object stores |`,
    'nb_joplin_notes',
    at(2022, 12, 1, 13, 0),
    at(2022, 12, 10, 10, 0)
  ));

  notes.push(makeNote(
    'note_mobile_tips',
    'Mobile tips',
    `Joplin on a phone works best with short notes and tags. Attachments sync when the connection comes back.`,
    'nb_joplin_notes',
    at(2022, 12, 2, 9, 0),
    at(2022, 12, 9, 18, 0)
  ));

  notes.push(makeNote(
    'note_faq',
    'FAQ',
    `**Can I use Joplin offline?**

Yes. Notes are stored locally and synchronisation only runs when a target is configured.`,
    'nb_joplin_notes',
    at(2022, 12, 2, 10, 0),
    at(2022, 12, 9, 16, 0)
  ));

  notes.push(makeNote(
    'note_feature_requests',
    'Feature requests',
    `Ideas for the next iteration:

* A small sync status indicator
* More keyboard shortcuts
* A quick way to jump between notebooks`,
    'nb_joplin_notes',
    at(2022, 12, 2, 11, 0),
    at(2022, 12, 9, 14, 0)
  ));

  // -------------------------------------------------------------------------
  // Notes 3 (6)
  // -------------------------------------------------------------------------

  notes.push(makeNote(
    'note_meeting_notes',
    'Meeting notes',
    `## Monday

* Review the week
* Agree the priorities
* Share the action list`,
    'nb_notes_3',
    at(2022, 12, 3, 9, 0),
    at(2022, 12, 8, 18, 0)
  ));

  notes.push(makeNote(
    'note_reading_list',
    'Reading list',
    `Books and articles to read next:

* The Design of Everyday Things
* The Master and Margarita
* A Field Guide to Getting Lost`,
    'nb_notes_3',
    at(2022, 12, 3, 10, 0),
    at(2022, 12, 8, 16, 0)
  ));

  notes.push(makeNote(
    'note_project_ideas',
    'Project ideas',
    `* A local-first recipe collection
* A printable weekly planner
* A small photo journal`,
    'nb_notes_3',
    at(2022, 12, 3, 11, 0),
    at(2022, 12, 8, 14, 0)
  ));

  notes.push(makeNote(
    'note_recipes',
    'Recipes',
    `## Summer jelly

* 500 ml apple juice
* 2 sheets of gelatine
* A squeeze of lemon

Serve cold with a spoonful of yoghurt.`,
    'nb_notes_3',
    at(2022, 12, 3, 12, 0),
    at(2022, 12, 8, 12, 0)
  ));

  notes.push(makeNote(
    'note_travel_checklist',
    'Travel checklist',
    `- [ ] Passport
- [x] Charger
- [ ] Train tickets
- [ ] Book the hotel`,
    'nb_notes_3',
    at(2022, 12, 3, 13, 0),
    at(2022, 12, 8, 10, 0),
    true,
    false
  ));

  notes.push(makeNote(
    'note_shopping_list',
    'Shopping list',
    `- [ ] Oats
- [ ] Coffee
- [x] Olive oil
- [ ] Bread`,
    'nb_notes_3',
    at(2022, 12, 3, 14, 0),
    at(2022, 12, 8, 8, 0),
    true,
    false
  ));

  // -------------------------------------------------------------------------
  // Notes 4 (5)
  // -------------------------------------------------------------------------

  notes.push(makeNote(
    'note_archive_2021',
    'Archive 2021',
    `A place for older notes that are no longer active but are worth keeping.`,
    'nb_notes_4',
    at(2022, 12, 4, 9, 0),
    at(2022, 12, 7, 18, 0)
  ));

  notes.push(makeNote(
    'note_contacts',
    'Contacts',
    `Name — phone

The rest of the contact list lives in the phone's address book.`,
    'nb_notes_4',
    at(2022, 12, 4, 10, 0),
    at(2022, 12, 7, 16, 0)
  ));

  notes.push(makeNote(
    'note_renewals',
    'Renewals',
    `- [ ] Domain name
- [ ] Home insurance
- [ ] Magazine subscription`,
    'nb_notes_4',
    at(2022, 12, 4, 11, 0),
    at(2022, 12, 7, 14, 0),
    true,
    false
  ));

  notes.push(makeNote(
    'note_gift_ideas',
    'Gift ideas',
    `* Garden gloves with a good grip
* A framed photograph from the coast trip
* A new reading lamp`,
    'nb_notes_4',
    at(2022, 12, 4, 12, 0),
    at(2022, 12, 7, 12, 0)
  ));

  notes.push(makeNote(
    'note_home_repairs',
    'Home repairs',
    `* Replace the kitchen tap washer
* Tighten the hall shelf
* Paint the balcony railing in spring`,
    'nb_notes_4',
    at(2022, 12, 4, 13, 0),
    at(2022, 12, 7, 10, 0)
  ));

  return notes;
}
