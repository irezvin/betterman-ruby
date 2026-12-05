module BMan
  class CLI
    USAGE = <<~TEXT
      Usage: bman [-o] [section] page
             bman [-o] [--format NAME] file
             command | bman [-o] [--format NAME] -

        bman find
        bman 5 crontab
        bman ./local-page.1
        bman README.md
        bman fix.patch
        git log -p | bman -
        bman -o find           start with the outline focused
        bman --format diff changes.txt
        bman --outline find    print the document tree and exit

      Formats: markdown, diff. Without --format they are guessed.
    TEXT

    def initialize(arguments, input: $stdin, output: $stdout, errors: $stderr)
      @arguments = arguments.dup
      @input = input
      @output = output
      @errors = errors
    end

    def run
      return help if @arguments.empty? || @arguments.intersect?(["-h", "--help"])

      outline = @arguments.delete("--outline")
      focus_outline = !!@arguments.delete("-o")
      library = Library.new
      page = open_page(library, take_format)

      if outline || !@output.tty?
        print_outline(library.load(page, 80))
      else
        App.new(library, page, focus_outline: focus_outline).run
      end
      0
    rescue Error => error
      @errors.puts "bman: #{error.message}"
      1
    end

    private

    def take_format
      index = @arguments.index("--format")
      return unless index

      _, name = @arguments.slice!(index, 2)
      name || raise(Error, "--format needs a name")
    end

    def open_page(library, format)
      raise Error, "no page given" if @arguments.empty?

      if @arguments == Source::STDIN
        library.add(Source::STDIN, Source.piped(read_input, format))
        Source::STDIN
      elsif format
        chosen = Source.format(format)
        chosen.normalize(@arguments).tap { library.add(it, chosen.new(it)) }
      else
        Source.normalize(@arguments)
      end
    end

    def read_input
      raise Error, "nothing is piped in" if @input.tty?

      @input.read.to_s.dup.force_encoding(Encoding::UTF_8).scrub
    end

    def help
      @output.puts USAGE
      0
    end

    def print_outline(document)
      @output.puts document.title
      document.nodes.each { |node| @output.puts "#{"  " * node.depth}#{node.title}" }
    end
  end
end
