require "open3"
require "io/console"
require "set"

module BMan
  Error = Class.new(StandardError)
end

require_relative "bman/styled_line"
require_relative "bman/node"
require_relative "bman/parser"
require_relative "bman/document"
require_relative "bman/man_source"
require_relative "bman/search"
require_relative "bman/viewport"
require_relative "bman/ui/ansi"
require_relative "bman/ui/screen"
require_relative "bman/ui/input"
require_relative "bman/ui/terminal"
require_relative "bman/ui/page_pane"
require_relative "bman/ui/tree_pane"
require_relative "bman/ui/breadcrumb"
require_relative "bman/ui/dropdown"
require_relative "bman/ui/status_bar"
require_relative "bman/app"
require_relative "bman/cli"
