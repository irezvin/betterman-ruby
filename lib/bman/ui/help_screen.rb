module BMan
  module UI
    class HelpScreen
      TEXT = <<~HELP
        What this is
          bman shows a man page, Markdown file or patch as a tree: sections, files,
          hunks or entries such as options. The top bar is the path to what you are
          reading. The tree on the left shows where it sits.

        Finding things
          Press / and type. The page follows as you type and the tree keeps only the
          matches and their parents. Enter confirms, Tab confirms and moves to the tree.
          Queries starting with - go to the option's own entry first.

          /               search                      n p       next, previous match
          ctrl-n ctrl-p   next, previous while typing esc       clear the search

        Moving around the page
          j k, arrows     scroll a line               space b   page down, up
          d u             half a page                 g G       top, bottom
          ] [             next, previous heading      mouse     wheel scrolls

        Headings
          m, o            menu of neighbouring headings (or click the top bar)
                          in the menu, h and l go up and down a level
          tab, shift-tab  switch between the page and the tree
          in the tree     j k move, h l fold, pgup pgdn page, enter or click opens
          t               show or hide the tree

        References to other pages (xargs(1), or links between Markdown files)
          r               show hint letters, then type one; q or esc hides them
          } {             select the next, previous reference
          enter, ctrl-]   open the selected reference, or click any reference

        Going back and forward
          History steps between pages: only following a reference adds to it. Each
          page comes back as you left it. The bottom bar names where you will land.

          ctrl-left, ctrl-o, backspace     back
          ctrl-right, ctrl-\\               forward

        Patches
          Added lines are green, removed lines red. In an edited line the changed
          part has a solid background.

        Leaving
          q               quit, or close this help
      HELP

      def initialize(height)
        @lines = TEXT.lines(chomp: true)
        @viewport = Viewport.new(total: @lines.size, height: height)
      end

      def resize(height) = @viewport.resize(total: @lines.size, height: height)

      def scroll(delta) = @viewport.scroll_by(delta)

      def draw(screen, rows, width)
        screen.put(0, 0, Ansi.paint(Ansi.fit(" bman help", width), :bar))
        (rows - 2).times { |offset| screen.put(1 + offset, 0, render(@viewport.top + offset, width)) }
        screen.put(rows - 1, 0, Ansi.paint(Ansi.fit(" q close  j k scroll", width), :reverse))
      end

      private

      def render(number, width)
        line = @lines.fetch(number, "")
        text = Ansi.fit(" #{line}", width)
        line.match?(/\A\S/) ? Ansi.paint(text, :heading) : text
      end
    end
  end
end
