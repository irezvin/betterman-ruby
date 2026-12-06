# BetterMan (`bman`)

A man page, Markdown and patch viewer that understands the structure of a page:
sections, subsections and tagged items such as `EXPRESSION › GLOBAL OPTIONS › -depth`.

Needs Ruby 3.4 and man-db. No gems are required to run it.

```sh
bin/bman find
bin/bman 5 crontab
bin/bman --outline find     # print the outline and exit
bin/bman -o find            # start with the outline focused
bin/bman README.md
bin/bman fix.patch
git log -p | bin/bman -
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
| `tab` or `shift-tab` | switch focus between page and tree |
| `j` `k` `pgup` `pgdn` `home` `end` in the tree | move through entries, with the page following |
| `h` `l` in the tree | fold and unfold |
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

Files ending in `.md`, `.markdown`, `.mdown` or `.mkd` open the same way as man pages. The
text is shown as written, `#` marks included, with colour and emphasis added on top. Only
tables are redrawn, with box characters, or listed row by row when they have too many columns.

Headings form the tree. In a link to a Markdown file that exists, or to a heading such as
`#keys` or `other.md#setup`, the link text works like a reference. Long lines are wrapped.

Headings and tables inside block quotes are not recognised, and wide characters such as emoji
can push table borders out of line.

## Patches

`.diff` and `.patch` files, and piped `git show`, `git log -p` or `git diff`, get an outline of
files and changes. A change is titled by its first changed line and size, such as `178: +30 -40`. New files are
marked `+` and deleted files `-` when the patch says so.
Output with several commits groups the files by commit. Added and removed lines are coloured, and where a line was edited
the changed words or characters get a solid background. A file name works as a
reference when the file exists and `bman` can open its format.

To use it for git diffs:

```sh
git config --global pager.diff 'bman -'
git config --global pager.show 'bman -'
```

## Code blocks in Markdown

Fenced blocks with a language are syntax highlighted when `python3` can import
[Pygments](https://pygments.org). Without it, or for unlabelled blocks, code has a single colour.

`diff` and `patch` blocks are drawn like patches, and each `@@` hunk becomes an entry in the
tree under the nearest heading. A converter can use this to describe changes by structure:

````markdown
# lib/cart.rb
## Cart
### total

```diff
@@ -29 +29 @@
-    total = sum
+    total = sum.round(2)
```
````

Put names such as `__init__` in backticks inside headings, so they are not read as formatting.

## Feeding it other formats

Anything that can print Markdown can be browsed:

```sh
some-converter input | bman --format markdown -
```

Headings become the tree and links to local files become references. A format that needs its
own layout gets a class like `lib/bman/diff_source.rb`: subclass `FileSource`, list
`EXTENSIONS`, return layout rows from `render`, and add it to `Source::FORMATS`.

## Reading the code

| File | Responsibility |
|---|---|
| `lib/bman/source.rb`, `file_source.rb` | picks a source for a page or a pipe |
| `lib/bman/man_source.rb` | runs `man` and captures its output |
| `lib/bman/markdown_source.rb`, `markdown/` | parses and lays out Markdown |
| `lib/bman/diff_source.rb`, `diff/` | parses and lays out patches |
| `lib/bman/layout/` | shared wrapping, tables and document building |
| `lib/bman/syntax/` | syntax highlighting through Pygments |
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

## License

MIT. See [LICENSE](LICENSE).
