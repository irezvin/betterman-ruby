module BMan
  Anchor = Data.define(:path, :offset) do
    def self.capture(document, line)
      node = document.node_at(line)
      new(path: node.path, offset: line - node.start_line)
    end

    def resolve(document) = document.node_for_path(path).start_line + offset
  end
end
