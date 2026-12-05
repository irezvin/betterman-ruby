module BMan
  class Library
    def initialize(source: Source)
      @source = source
      @sources = {}
      @documents = {}
    end

    def add(arguments, source)
      @sources[arguments] = source
    end

    def load(arguments, width)
      @documents[[arguments, width]] ||= source_for(arguments).load(width)
    end

    private

    def source_for(arguments) = @sources[arguments] || @source.for(arguments)
  end
end
