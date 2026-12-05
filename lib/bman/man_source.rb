module BMan
  class ManSource
    def self.normalize(arguments) = arguments

    def initialize(arguments)
      @arguments = arguments
    end

    def load(width)
      self.class.parse(render(width), fallback_title: @arguments.last)
    end

    def self.parse(output, fallback_title:)
      lines = output.each_line(chomp: true).map { |raw| StyledLine.parse(raw) }
      lines = trim_blank(lines)
      raise Error, "the manual page is empty" if lines.empty?

      header, *body, _footer = lines
      title = header.text[/\A\S+\(\w+\)/] || fallback_title
      Parser.new(trim_blank(body), title: title).parse
    end

    def self.trim_blank(lines)
      lines.drop_while(&:blank?).reverse.drop_while(&:blank?).reverse
    end

    private

    def render(width)
      environment = {
        "MANWIDTH" => width.to_s,
        "MAN_KEEP_FORMATTING" => "1",
        "GROFF_NO_SGR" => "1",
        "MANOPT" => nil
      }
      output, errors, status = Open3.capture3(environment, "man", "--pager=cat", "--nh", "--nj", *@arguments)
      raise Error, errors.strip unless status.success?

      output.force_encoding(Encoding::UTF_8).scrub
    rescue Errno::ENOENT
      raise Error, "the `man` command is not installed"
    end
  end
end
