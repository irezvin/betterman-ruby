module BMan
  class Document
    attr_reader :lines, :root

    def initialize(lines:, root:, owners:)
      @lines = lines
      @root = root
      @owners = owners
    end

    def title = root.title

    def size = lines.size

    def node_at(index) = @owners.fetch(index.clamp(0, [size - 1, 0].max), root)

    def first_content_line(from)
      (from...size).find { |index| !lines[index].blank? } || from
    end

    def nodes = root.descendants

    def node_for_path(titles)
      titles.reduce(root) do |node, title|
        node.children.find { |child| child.title == title } || (break node)
      end
    end
  end
end
