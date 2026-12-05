module BMan
  class Parser
    SUBSECTION_INDENT = 3
    MAX_PLAIN_TAG_LENGTH = 30
    MAX_INLINE_TAG_WIDTH = 16
    MIN_PROSE_LENGTH = 30
    INLINE_TAG = /\A(?<indent> *)(?<tag>\S(?:.*?\S)??)(?<gap> {2,})\S/
    SENTENCE_END = /[.?!:]\z/
    NAME_LIST = /\A\S+(?:, \S+)*\z/
    WRAPPED_NAME_LIST = /\A(?:\S+, )*\S+,\z/
    UNTAGGED_SECTIONS = ["SYNOPSIS"].freeze
    BULLETS = ["•", "·", "◦"].freeze

    def initialize(lines, title:)
      @lines = lines
      @root = Node.new(title: title, kind: :root, start_line: 0)
      @stack = [@root]
      @tag_end = -1
    end

    def parse
      owners = @lines.each_index.map do |index|
        visit(index) unless @lines[index].blank? || index <= @tag_end
        @stack.last
      end

      Document.new(lines: @lines, root: @root, owners: owners, references: ReferenceScanner.new(@lines).scan)
    end

    private

    def visit(index)
      line = @lines[index]

      case line.indent
      when 0
        open_node(:section, line.text, index) { |node| node.root? }
      when SUBSECTION_INDENT
        open_node(:subsection, line.text.strip, index) { |node| node.root? || node.kind == :section }
      else
        close_items(line.indent)
        tag = tag_at(index)
        push(:item, tag, index) if tag
      end
    end

    def open_node(kind, title, index)
      @stack.pop until yield(@stack.last)
      push(kind, title, index)
    end

    def push(kind, title, index)
      indent = @lines[index].indent
      @stack << Node.new(title: title, kind: kind, start_line: index, indent: indent, parent: @stack.last)
    end

    def close_items(indent)
      @stack.pop while @stack.last.item? && indent <= @stack.last.indent
    end

    def tag_at(index)
      return if untagged_section? || !may_start_tag?(index)

      title = inline_tag(index) || hanging_tag(index)
      title unless title && ignored_tag?(title)
    end

    def untagged_section?
      section = @stack[1]
      section && UNTAGGED_SECTIONS.include?(section.title)
    end

    def may_start_tag?(index)
      return true if index.zero?

      line = @lines[index]
      previous = @lines[index - 1]
      previous.blank? ||
        previous.indent > line.indent ||
        previous.indent <= SUBSECTION_INDENT ||
        (previous.indent == line.indent && option_like?(previous))
    end

    def inline_tag(index)
      aligned_tag(index) || compact_tag(index)
    end

    def aligned_tag(index)
      line = @lines[index]
      body = deeper_line_after(index)
      return unless body && word_starts_at?(line, body.indent)

      title = line.text[line.indent...body.indent].rstrip
      return unless fits_inline?(line, body.indent, title)

      wide_gap = line.text[body.indent - 2] == " "
      title if wide_gap ? option_like?(line) || plain_tag?(title) : option_like?(line) && prose_at?(line, body.indent)
    end

    def compact_tag(index)
      line = @lines[index]
      match = INLINE_TAG.match(line.text)
      return unless match && option_like?(line)

      body_column = match.end(:gap)
      return unless fits_inline?(line, body_column, match[:tag])

      match[:tag] if ends_item_after?(index, line.indent)
    end

    def hanging_tag(index)
      last = last_tag_line(index)
      return unless deeper_line_after(last)

      title = @lines[index..last].map { |line| line.text.strip }.join(" ")
      return unless option_like?(@lines[index]) || plain_tag?(title)

      @tag_end = last
      title
    end

    def last_tag_line(index)
      index += 1 while wraps_onto_next_line?(index)
      index
    end

    def wraps_onto_next_line?(index)
      line = @lines[index]
      following = @lines[index + 1]
      following && !following.blank? && following.indent == line.indent &&
        line.text.strip.match?(WRAPPED_NAME_LIST)
    end

    def deeper_line_after(index)
      following = @lines[index + 1]
      following if following && !following.blank? && following.indent > @lines[index].indent
    end

    def ends_item_after?(index, tag_indent)
      following = @lines[index + 1]
      following.nil? || following.blank? || following.indent <= tag_indent
    end

    def word_starts_at?(line, column)
      line.text[column - 1] == " " && line.text[column]&.match?(/\S/)
    end

    def fits_inline?(line, body_column, title)
      body_column - line.indent <= MAX_INLINE_TAG_WIDTH && !title.match?(SENTENCE_END)
    end

    def prose_at?(line, column)
      !line.styled_at?(column) &&
        line.text[column].match?(/\p{Upper}/) &&
        line.text.length - column >= MIN_PROSE_LENGTH
    end

    def ignored_tag?(title)
      BULLETS.include?(title) || title.start_with?("$ ") || title.end_with?("\\")
    end

    def option_like?(line)
      line.styled_at?(line.indent) || line.text[line.indent] == "-"
    end

    def plain_tag?(title)
      return false if title.match?(SENTENCE_END)

      title.length <= MAX_PLAIN_TAG_LENGTH || title.match?(NAME_LIST)
    end
  end
end
