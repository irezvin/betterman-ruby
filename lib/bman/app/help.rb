module BMan
  class App
    module Help
      private

      def open_help
        @mode_before_help = @mode
        @help = UI::HelpScreen.new(body_height)
        @mode = :help
      end

      def close_help
        @help = nil
        @mode = :page
        focus_tree if @mode_before_help == :tree
      end

      def handle_help_key(key)
        case key
        in "q" | "?" | :escape then close_help
        in "j" | :down | :enter then @help.scroll(1)
        in "k" | :up then @help.scroll(-1)
        in " " | :page_down then @help.scroll(body_height - 1)
        in "b" | :page_up then @help.scroll(1 - body_height)
        else nil
        end
      end

      def handle_help_mouse(mouse)
        case mouse.action
        in :wheel_up then @help.scroll(-App::WHEEL_STEP)
        in :wheel_down then @help.scroll(App::WHEEL_STEP)
        else nil
        end
      end

      def draw_help
        screen = UI::Screen.new
        @help.draw(screen, @rows, @cols)
        @terminal.draw(screen)
      end
    end
  end
end
