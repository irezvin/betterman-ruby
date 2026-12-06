# Planning: from a man viewer to an outline ecosystem

Notes from a design discussion, written 2026-12-05. Nothing here is decided or
implemented unless it says so. Proposals are starting points for the next session.

## Where we are

`bman` reads man pages, Markdown and patches, from files or pipes. It shows an
outline, a path bar, search, links with history, and highlighted code. It is
already in daily use, aliased as `man`. That has to keep working through any
restructuring.

Internally every source already produces the same `Document` (styled lines, a
heading tree, references), and the interface knows nothing else. That is the
natural seam for a split.

## The concern

Too much is piling into one tool. The Unix alternative is a contract, an outline
format, with independent producers and consumers:

```sh
man find | man2outline | outliner
```

The goal is a usable, multi-purpose TUI outline viewer and the starting point of a
small ecosystem around it, including multi-file projects shown as one outline and
very large outlines.

## Prior art

From a few web searches and READMEs. Apart from reading about them, none of these
were tried, and the search was not exhaustive.

| Tool | Input | Note |
|---|---|---|
| [ov](https://github.com/noborus/ov) | Any text | Pager with a section sidebar driven by regular expressions |
| [treemd](https://github.com/Epistates/treemd) | Markdown, stdin | Foldable tree beside the text; very close to `bman` for Markdown |
| [mdx](https://github.com/michiel/mdx), [Frogmouth](https://github.com/Textualize/frogmouth) | Markdown | Contents sidebar |
| [qman](https://wiki.gentoo.org/wiki/Qman), [mantui](https://github.com/preiter93/mantui) | Man pages | Man viewers with navigation |
| `info` / `makeinfo` | Info files | A real producer and viewer split, shaped around Texinfo |
| `man2html \| w3m` | HTML | A working pipeline with links |
| `ctags` | Source code | Widely used symbol format, but it points into files and carries no text |

No small, pipeable format carrying **text, outline and links** with a generic tree
viewer on top turned up. What seems distinctive in `bman` is the combination: a
path bar that follows the position, search that filters the tree but keeps parents,
and links with history across formats.

## Directions

1. **Build the contract**, kept very small. (Suggested, and the discussion has been
   heading this way.)
2. **Adopt HTML** as the input. Many converters exist, but parsing real-world HTML
   leads towards writing a browser.
3. **Stay one tool**, with Markdown on stdin as the informal contract.

## The format: one vocabulary in several places

Every form says "at line N there is a heading, at level L, called T". The viewer
would understand only form 1; the others are small readers that turn into it.
All names and markers below are placeholders.

### 1. Full stream, for machines

```json
{"outline":1,"title":"FIND(1)"}
{"text":"EXPRESSION","headings":[[1,"EXPRESSION"]],"spans":[[0,10,"bold"]]}
{"text":"   see xargs(1)","links":[[7,15,"man:xargs(1)"]]}
```

Self-contained and styled. Suits man pages, where there is no source worth keeping.

### 2. Outline first, source untouched

```
@outline 1 lang=php
3 # Shop
5 ## Cart
12 ### total
@source src/Cart.php
```

`@source` either names a file or introduces the text itself.

### 3. Tags inside the source, in the language's own comments

```php
// @o ## Cart
class Cart
```

```sql
-- @o # Reports
```

```diff
@@ -29 +29 @@ @o ### total
```

A tag on its own line names what follows; a trailing tag names its own line. The
reader only needs to know common comment openers (`//`, `#`, `--`, `;`, `<!--`,
`@@`), not every language.

### 4. Possibly: rules with no producer at all

```sh
outliner --heading 1='^diff --git (.*)'
```

## Draft rules

- Styles are semantic names (`bold`, `keyword`, `added`); the viewer owns colours.
- One link target syntax for every form: `man:xargs(1)`, `file:docs/other.md#setup`.
- The viewer maps a target (scheme or file extension) to a producer command.
- The viewer wraps long lines. Producers that must fill text themselves (man,
  tables) read `OUTLINE_WIDTH`, and the viewer re-runs the ones it started when
  resized.
- Streams concatenate: `cat a.outline b.outline` is a valid two-document outline.
- One record per line, so `grep`, `head` and `jq` keep working.
- Entries can point at text without carrying it, so files load when opened.
- Unknown fields are ignored.
- `kind` and `badge` are separate from the title (filter by "method"; show
  `+30 -40` without it being part of the name).

## Traps to settle

| Trap | Proposed rule |
|---|---|
| Inline `@source -` running to end of input cannot be concatenated | Give it a line count or an end marker |
| A file that only mentions tags gets parsed as tagged | Opt in with a first-line signature or a flag |
| Line numbers in form 2 go stale | Optional checksum, warn on mismatch |
| Tag lines added to a patch break its line counts | Tag only after `@@`; `git apply --check -R` and `patch -R --dry-run` accepted a rewritten header text |
| Tags in changed code appear in `+` and `-` lines | In patch mode, ignore tags in hunk bodies |
| JSON and other formats without comments | Use form 1 or 2 |

## Composition

If the contract is right, a project view needs no special feature:

```sh
for f in src/*.php; do php2outline "$f"; done | outline-nest src | outliner
git diff | diff2outline | outline-grep total | outliner
rg --json total | rg2outline | outliner
```

## Very large outlines

- **Hoist:** make any node the temporary root; the path bar shows the way back.
- **Path search:** `cart/tot` matches `total` inside `Cart`.
- **Filter by kind:** only classes, only changed entries.
- **Fold to depth:** one key per level.
- **Lazy children:** run a file's producer only when it is expanded.

Laziness means search in the viewer cannot see unloaded files. Suggested split:
`/` searches the outline and loaded text, and project-wide search is another
producer (`rg2outline`). Today `bman` lays out the whole document up front, about
1.5 s for a 6,500-line changelog, so projects need laziness.

## What would make it an ecosystem

1. A one-page spec, small enough that a producer is an evening's script.
2. Example files that any producer or viewer can test against.
3. `outline-check`, which says exactly what is wrong with a stream.
4. The viewer, plus two or three producers that are quite unlike each other.
5. One consumer that is not a viewer, such as `outline-grep`, to prove the format
   is more than the app's internal state written out.

## Source code and semantic information

Checked on this machine:

| Tool | Finding |
|---|---|
| Universal Ctags 6.2.1 | JSON output. For PHP it gives `scope` (`Shop\\Cart`) but no `end`. It mis-scoped Ruby endless methods in this repository |
| Prism 1.5.3 | Built into Ruby; the accurate choice for Ruby sources |
| git `diff=ruby` and similar | Puts the enclosing definition after `@@`, one level only |
| Pygments | Already used for highlighting |

`sem`, `difftastic` (JSON output unstable) and tree-sitter were considered but are
not installed. Integrating any of these for patches was postponed.

For the idea of annotating changes as File > Class > Method, Markdown with diff
islands works today: write `#` headings around ` ```diff ` blocks.

### PHP producer prototype

Turns a source file into Markdown that today's `bman` already reads:
`ruby code2md.rb Cart.php | bin/bman -o -`. It worked on a small sample and on an
1807-line PEAR installer (about 0.5 s). It is kept here as a throwaway.

```ruby
require "json"

path = ARGV.fetch(0)
language = ARGV.fetch(1, File.extname(path).delete_prefix("."))
source = File.readlines(path, chomp: true, encoding: "utf-8").map(&:scrub)
kinds = %w[namespace class interface trait enum function method]

output = IO.popen(["ctags", "--output-format=json", "--fields=+neK", "-f", "-", File.expand_path(path)], &:read)
symbols = output.lines.map { JSON.parse(_1) }.select { kinds.include?(_1["kind"]) }.sort_by { _1["line"] }

starts = symbols.map do |symbol|
  level = [2 + symbol["scope"].to_s.split(/\\|::|\./).size, 6].min

  first = symbol["line"] - 1
  first -= 1 while first.positive? && source[first - 1].match?(%r{\A\s*(/\*|\*|//|#\[)})
  [first, "#{"#" * level} `#{symbol["name"]}`"]
end

puts "# `#{File.basename(path)}`"
cuts = [0, *starts.map(&:first), source.size]
[nil, *starts.map(&:last)].zip(cuts.each_cons(2)).each do |heading, (from, to)|
  puts "", heading if heading
  puts "", "~~~~#{language}", source[from...to], "~~~~" if to > from
end
```

## Open questions

| Question | Current leaning |
|---|---|
| Read-only, or `Enter` opens `$EDITOR` at the line? | Read-only with an editor jump; entries then need a real file and line |
| Snapshot, or live updates? | Snapshot with a reload key |
| Tag marker: `@o` or `@outline`? | Open; the longer one collides less |
| Show tags in the source? | Show verbatim, dimmed, with a key to hide |
| Who writes producers: only the author, or others? | Open; affects how strict the spec must be |
| Encoding of form 1 | JSON Lines |
| One repository or several? | Open |
| Which real project should be the first test? | Open |

## Suggested next steps

1. Try `ov` on a man page and `treemd` on a Markdown file, to confirm the gap.
2. Pick one real multi-file project.
3. Draft a one-page `FORMAT.md`.
4. Write a throwaway producer for that project against the draft and note where it
   hurts: size, nesting directories over files over classes, reloading after edits.
5. Write the same producer as form 2 and form 3 to see which is pleasant.
6. Only then move code: split `bman` into the viewer and producers, keeping
   `bman` working as the `man` replacement.
