module BMan
  class Document
    attr_reader :lines, :root, :references

    def initialize(lines:, root:, owners:, references: [])
      @lines = lines
      @root = root
      @owners = owners
      @references = references
    end

    def title = root.title

    def size = lines.size

    def node_at(index) = @owners.fetch(index.clamp(0, [size - 1, 0].max), root)

    def first_content_line(from)
      (from...size).find { |index| !lines[index].blank? } || from
    end

    def nodes = root.descendants

    def node_for_path(path)
      path.reduce(root) do |node, (title, ordinal)|
        node.children.select { |child| child.title == title }[ordinal] || (break node)
      end
    end

    def node_for_anchor(anchor)
      nodes.find { |node| node.anchor == anchor.downcase }
    end

    def references_on(line)
      @references_by_line ||= references.flat_map { |reference| reference.spans.map { |span| [span.line, reference] } }
                                        .group_by(&:first)
                                        .transform_values { |pairs| pairs.map(&:last) }
      @references_by_line.fetch(line, [])
    end

    def reference_at(line, columns)
      references.find { |reference| reference.overlaps?(line, columns) }
    end
  end
end
