module BMan
  class Viewport
    attr_reader :top, :height, :total

    def initialize(total:, height:, top: 0)
      @total = total
      @height = height
      scroll_to(top)
    end

    def resize(total:, height:)
      @total = total
      @height = height
      scroll_to(top)
    end

    def max_top = [total - height, 0].max

    def scroll_to(line)
      @top = line.clamp(0, max_top)
    end

    def scroll_by(delta) = scroll_to(top + delta)

    def visible?(line) = line >= top && line < top + height

    def reveal(line, heading:)
      if line - heading < height
        scroll_to(heading)
      else
        scroll_to(line - height / 2)
      end
    end

    def progress
      return 100 if max_top.zero?

      top * 100 / max_top
    end
  end
end
