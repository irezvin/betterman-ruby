module BMan
  class CLI
    USAGE = <<~TEXT
      Usage: bman [--outline] [section] page

        bman find
        bman 5 crontab
        bman ./local-page.1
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
      source = ManSource.new(@arguments)

      if outline || !interactive?
        print_outline(source.load(80))
      else
        App.new(source).run
      end
      0
    rescue Error => error
      @errors.puts "bman: #{error.message}"
      1
    end

    private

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
