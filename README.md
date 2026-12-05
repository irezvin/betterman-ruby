# BetterMan (`bman`)

A man page and Markdown viewer that understands the structure of a page:
sections, subsections and tagged items such as `EXPRESSION › GLOBAL OPTIONS › -depth`.

Needs Ruby 3.4 and man-db. No gems are required to run it.

```sh
bin/bman find
bin/bman 5 crontab
bin/bman --outline find
bin/bman README.md
rake test
```

To run it as `bman` from anywhere:

```sh
ln -s "$PWD/bin/bman" ~/.local/bin/bman
```

## Keys

| Key | Action |
|---|---|
| `j` `k`, arrows, mouse wheel | scroll |
| space, `b`, `d`, `u`, `g`, `G` | page, half page, top, bottom |
| `]` `[` | next and previous heading |
| `/` | incremental search |
| `n` `p` | next and previous match |
| `tab` while typing the search | confirm it and move focus to the filtered tree |
| `ctrl-n` `ctrl-p` | next and previous match while still typing the search |
| `esc` | clear the search and the tree filter |
| `m` or `o`, or click the top bar | menu of neighbouring headings |
| `tab` or `shift-tab` | switch focus between page and tree (`j` `k` `h` `l` `enter`, `pgup` `pgdn`) |
| `t` | show or hide the tree |
| `r`, then the highlighted letter | open a reference such as `xargs(1)` |
| `}` `{` | select the next or previous reference |
| `enter`, `ctrl-]`, or click | open the selected or clicked reference |
| `ctrl-left`, `backspace`, `ctrl-o`, mouse back | go back |
| `ctrl-right`, `ctrl-\`, mouse forward | go forward |
| `?` | help screen (`q` closes it) |
| `q` | quit |

While a search is active the tree shows only matching entries and their parents.
A match scrolls the nearest header to the top of the screen when both fit.
Queries that start with `-` jump to the option's own header first.
Searches ignore case unless the query contains a capital letter.
Italic text is green and italic, or underlined on terminals without italics. References are
underlined in cyan.
A search match on a reference selects it, so `enter` opens it.
Hint letters are taken from the reference's own name where possible, so the text stays readable.
Otherwise the letter appears in the space before it, or after it, so no text is ever changed.
`q` or `esc` hides the hints.

The bottom bar shows where back and forward will take you, when there is somewhere to go.
Only following a reference adds to the history. Back and forward move between pages, and each
page comes back as you left it: scroll position, search, selected reference and tree folds.
Moving around inside a page adds nothing.

## Markdown

Files ending in `.md`, `.markdown`, `.mdown` or `.mkd` open the same way as man pages.
Headings form the tree. Links to Markdown files that exist, and to headings such as
`#keys` or `other.md#setup`, work like references. Other links show their address.
Tables are drawn with box characters, or listed row by row when they have too many columns.

This is a subset of Markdown: headings, paragraphs, emphasis, code, lists, task lists,
quotes, rules, tables and links. HTML is mostly dropped, and wide characters such as
emoji can push table borders out of line.

## Reading the code

| File | Responsibility |
|---|---|
| `lib/bman/source.rb` | picks a source for a page |
| `lib/bman/man_source.rb` | runs `man` and captures its output |
| `lib/bman/markdown_source.rb`, `markdown/` | parses and lays out Markdown |
| `lib/bman/styled_line.rb` | decodes bold and italic |
| `lib/bman/parser.rb` | turns indentation into a tree |
| `lib/bman/node.rb`, `document.rb` | the tree and the page |
| `lib/bman/search.rb` | matches, ordering, tree filter |
| `lib/bman/viewport.rb` | scroll positioning |
| `lib/bman/reference.rb`, `reference_scanner.rb` | finds references to other pages |
| `lib/bman/history.rb`, `position.rb`, `anchor.rb` | back and forward |
| `lib/bman/library.rb` | loads and caches pages |
| `lib/bman/app.rb` | state and event handling |
| `lib/bman/app/` | navigation, reference selection and help |
| `lib/bman/ui/` | terminal input and the on-screen widgets |

A good reading order is the order of this table.
