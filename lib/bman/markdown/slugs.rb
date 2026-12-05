module BMan
  module Markdown
    class Slugs
      def initialize
        @seen = Hash.new(0)
      end

      def claim(title)
        slug = title.downcase.gsub(/[^\p{Word}\- ]/, "").tr(" ", "-")
        count = @seen[slug]
        @seen[slug] += 1
        count.zero? ? slug : "#{slug}-#{count}"
      end
    end
  end
end
