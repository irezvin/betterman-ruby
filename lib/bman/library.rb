module BMan
  class Library
    def initialize(source: ManSource)
      @source = source
      @documents = {}
    end

    def load(arguments, width)
      @documents[[arguments, width]] ||= @source.new(arguments).load(width)
    end
  end
end
