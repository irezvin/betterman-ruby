module BMan
  class History
    LIMIT = 100

    def initialize
      @past = []
      @future = []
    end

    def push(position)
      @past.push(position)
      @past.shift if @past.size > LIMIT
      @future.clear
    end

    def back(current) = travel(from: @past, to: @future, current: current)

    def forward(current) = travel(from: @future, to: @past, current: current)

    def previous = @past.last

    def upcoming = @future.last

    private

    def travel(from:, to:, current:)
      return if from.empty?

      to.push(current)
      from.pop
    end
  end
end
