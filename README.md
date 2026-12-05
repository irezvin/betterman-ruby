# BetterMan (`bman`)

A man page viewer that understands the structure of a page:
sections, subsections and tagged items such as `EXPRESSION › GLOBAL OPTIONS › -depth`.

Needs Ruby 3.4 and man-db. No gems are required to run it.

```sh
bin/bman find
bin/bman 5 crontab
bin/bman --outline find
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
| `q` | quit |

While a search is active the tree shows only matching entries and their parents.
A match scrolls the nearest header to the top of the screen when both fit.
Queries that start with `-` jump to the option's own header first.
Searches ignore case unless the query contains a capital letter.

## Reading the code

| File | Responsibility |
|---|---|
| `lib/bman/man_source.rb` | runs `man` and captures its output |
| `lib/bman/styled_line.rb` | decodes bold and underline |
| `lib/bman/parser.rb` | turns indentation into a tree |
| `lib/bman/node.rb`, `document.rb` | the tree and the page |
| `lib/bman/search.rb` | matches, ordering, tree filter |
| `lib/bman/viewport.rb` | scroll positioning |
| `lib/bman/app.rb` | state and event handling |
| `lib/bman/ui/` | terminal input and the on-screen widgets |

A good reading order is the order of this table.
