module BMan
  class Node
    attr_reader :title, :kind, :indent, :start_line, :parent, :children, :anchor

    def initialize(title:, kind:, start_line:, indent: 0, parent: nil, anchor: nil)
      @title = title
      @kind = kind
      @start_line = start_line
      @indent = indent
      @parent = parent
      @anchor = anchor
      @children = []
      parent&.children&.push(self)
    end

    def root? = kind == :root

    def item? = kind == :item

    def leaf? = children.empty?

    def lineage = parent ? [*parent.lineage, self] : [self]

    def depth = lineage.size - 1

    def descendants = children.flat_map { |child| [child, *child.descendants] }

    def siblings = parent ? parent.children : [self]

    def path = lineage.drop(1).map { |node| [node.title, node.ordinal] }

    def ordinal = siblings.take_while { |sibling| sibling != self }.count { |sibling| sibling.title == title }

    def inspect = "#<Node #{kind} #{title.inspect} line=#{start_line}>"
  end
end
