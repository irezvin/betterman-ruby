module BMan
  class Library
    def initialize(source: Source)
      @source = source
      @documents = {}
    end

    def load(arguments, width)
      @documents[[arguments, width]] ||= @source.for(arguments).load(width)
    end
  end
end
