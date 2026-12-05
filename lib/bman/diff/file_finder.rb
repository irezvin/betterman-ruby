module BMan
  module Diff
    class FileFinder
      def initialize(directories)
        @roots = directories.flat_map { [it, repository_root(it)] }.compact.uniq
      end

      def target(path)
        found = @roots.map { File.expand_path(path, it) }.find { Source.openable?(it) }
        Layout::LinkTarget.new(arguments: [found]) if found
      end

      private

      def repository_root(directory)
        Pathname.new(directory).ascend.find { (it + ".git").exist? }&.to_s
      end
    end
  end
end
