module BMan
  class App
    module References
      private

      def selected_on_screen
        @selected if @selected && @viewport.visible?(@selected.line)
      end

      def activate
        selected_on_screen ? follow(@selected) : scroll(1)
      end

      def follow_selected
        if @selected
          follow(@selected)
        else
          @notice = "no reference selected"
        end
      end

      def select_reference(step)
        target = neighbouring_reference(step)
        return @notice = "this page has no references" unless target

        @mode = :page
        @selected = target
        @viewport.reveal(target.line, heading: @document.node_at(target.line).start_line) unless selected_on_screen
        @pinned_line = target.line
      end

      def neighbouring_reference(step)
        references = @document.references
        current = selected_on_screen && references.index(@selected)
        return references[(current + step) % references.size] if current

        if step.positive?
          references.find { |reference| reference.line >= @viewport.top } || references.first
        else
          references.reverse.find { |reference| reference.line < @viewport.top + body_height } || references.last
        end
      end

      def start_hints
        visible = @document.references.select { |reference| @viewport.visible?(reference.line) }
        return @notice = "no references on screen" if visible.empty?

        shown = @viewport.top...(@viewport.top + body_height)
        @hints = UI::Hints.new(visible, lines: @document.lines, visible: shown)
        @mode = :hint
      end

      def stop_hints
        @hints = nil
        @mode = :page
      end

      def handle_hint_key(key)
        case key
        in :escape | :backspace | "q" then stop_hints
        in String
          reference = @hints.reference_for(key)
          return unless reference

          stop_hints
          follow(reference)
        else nil
        end
      end

      def reference_under(mouse)
        return unless mouse.row.between?(1, body_height) && mouse.col >= page_col

        column = mouse.col - page_col
        @document.reference_at(@viewport.top + mouse.row - 1, column..column)
      end
    end
  end
end
