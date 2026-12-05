module BMan
  class CLI
    USAGE = <<~TEXT
      Usage: bman [--outline] [section] page
             bman [--outline] file.md

        bman find
        bman 5 crontab
        bman ./local-page.1
        bman README.md
        bman --outline find    print the document tree and exit
    TEXT

    def initialize(arguments, output: $stdout, errors: $stderr)
      @arguments = arguments.dup
      @output = output
      @errors = errors
    end

    def run
      return help if @arguments.empty? || @arguments.intersect?(["-h", "--help"])

      outline = @arguments.delete("--outline")

      if outline || !interactive?
        print_outline(Source.for(@arguments).load(80))
      else
        App.new(Library.new, page_arguments).run
      end
      0
    rescue Error => error
      @errors.puts "bman: #{error.message}"
      1
    end

    private

    def page_arguments
      markdown = @arguments.size == 1 && MarkdownSource.markdown_name?(@arguments.first)
      markdown ? [File.expand_path(@arguments.first)] : @arguments
    end

    def help
      @output.puts USAGE
      0
    end

    def interactive? = $stdin.tty? && @output.tty?

    def print_outline(document)
      @output.puts document.title
      document.nodes.each { |node| @output.puts "#{"  " * node.depth}#{node.title}" }
    end
  end
end
