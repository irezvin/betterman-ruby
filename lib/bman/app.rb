module BMan
  class App
    include Navigation
    include References
    include Help

    WHEEL_STEP = 3
    MIN_PAGE_WIDTH = 40
    MAX_PAGE_WIDTH = 120
    MIN_WIDTH_FOR_TREE = 70

    def initialize(library, arguments, focus_outline: false, terminal: UI::Terminal.new)
      @library = library
      @history = History.new
      @terminal = terminal
      @show_tree = true
      @mode = :page
      @search = nil
      @dropdown = nil
      @selected = nil
      @hints = nil
      @help = nil
      @mode_before_help = nil
      @notice = nil
      @pinned_line = nil
      @running = true
      @origin = nil
      measure
      open_page(arguments)
      start_in_outline if focus_outline
    end

    def run
      @terminal.session do |events|
        render
        events.each do |event|
          handle(event)
          break unless @running

          render
        end
      end
    end

    private

    def measure
      @rows, @cols = @terminal.size
    end

    def tree_visible? = @show_tree && @cols >= MIN_WIDTH_FOR_TREE

    def tree_width = tree_visible? ? (@cols / 4).clamp(24, 44) : 0

    def page_col = tree_visible? ? tree_width + 2 : 1

    def page_width = [@cols - page_col, 1].max

    def body_height = [@rows - 2, 1].max

    def target_render_width = page_width.clamp(MIN_PAGE_WIDTH, MAX_PAGE_WIDTH)

    def relayout
      if target_render_width == @render_width
        @viewport.resize(total: @document.size, height: body_height)
      else
        restore(snapshot)
      end
    end

    def current_node
      line = @pinned_line || @document.first_content_line(@viewport.top)
      @document.node_at(line)
    end

    def breadcrumb = UI::Breadcrumb.new(current_node, @cols)

    def tree_filter = @search&.found? ? @search.visible_nodes : nil

    def render
      return draw_help if @mode == :help

      @tree.current = current_node
      @tree.filter = tree_filter
      @tree.focus if @mode == :tree && !@tree.cursor

      screen = UI::Screen.new
      breadcrumb.draw(screen, 0, active: @dropdown&.segment)
      draw_tree(screen) if tree_visible?
      draw_page(screen)
      draw_status(screen)
      @dropdown&.draw(screen)
      @terminal.draw(screen)
    end

    def draw_tree(screen)
      area = UI::Screen::Area.new(row: 1, col: 0, width: tree_width, height: body_height)
      @tree.draw(screen, area, focused: @mode == :tree)
      body_height.times { |line| screen.put(1 + line, tree_width, UI::Ansi.paint("│", :dim)) }
    end

    def draw_status(screen)
      status = UI::StatusBar.new(
        mode: @mode, search: @search, progress: @viewport.progress, notice: @notice,
        previous: @history.previous, upcoming: @history.upcoming
      )
      status.draw(screen, @rows - 1, @cols)
    end

    def draw_page(screen)
      body_height.times { |line| screen.put(1 + line, page_col - 1, " ") }
      area = UI::Screen::Area.new(row: 1, col: page_col, width: page_width, height: body_height)
      pane = UI::PagePane.new(
        document: @document, viewport: @viewport, search: @search, selected: @selected, hints: @hints
      )
      pane.draw(screen, area)
    end

    def handle(event)
      @notice = nil

      case event
      in :resize then handle_resize
      in :interrupt
        @running = false
      in UI::Input::Mouse
        handle_mouse(event)
      else
        send(:"handle_#{@mode}_key", event)
      end
    end

    def handle_resize
      measure
      close_menu if @mode == :menu
      stop_hints if @mode == :hint
      @mode = :page if @mode == :tree && !tree_visible?
      relayout
      @help&.resize(body_height)
    end

    def handle_page_key(key)
      case key
      in "q" then @running = false
      in "j" | :down then scroll(1)
      in :enter then activate
      in "k" | :up then scroll(-1)
      in " " | "f" | :page_down then scroll(body_height - 1)
      in "b" | :page_up then scroll(1 - body_height)
      in "d" | :half_page_down then scroll(body_height / 2)
      in "u" | :half_page_up then scroll(-body_height / 2)
      in "g" | :home then scroll(-@document.size)
      in "G" | :end then scroll(@document.size)
      in "/" then start_search
      in "n" then next_match(1)
      in "p" | "N" then next_match(-1)
      in :escape then clear_search
      in "m" | "o" then open_menu(deepest_segment)
      in "t" then toggle_tree
      in :tab then focus_tree
      in "]" then jump_heading(1)
      in "[" then jump_heading(-1)
      in "}" then select_reference(1)
      in "{" then select_reference(-1)
      in "r" then start_hints
      in "?" then open_help
      in :ctrl_bracket then follow_selected
      in :backspace | :ctrl_left | :ctrl_o then go_back
      in :ctrl_right | :ctrl_backslash then go_forward
      else nil
      end
    end

    def handle_tree_key(key)
      case key
      in "j" | :down then browse_tree { @tree.move(1) }
      in "k" | :up then browse_tree { @tree.move(-1) }
      in :page_down then browse_tree { @tree.move_page(1) }
      in :page_up then browse_tree { @tree.move_page(-1) }
      in "g" | :home then browse_tree { @tree.move_to_first }
      in "G" | :end then browse_tree { @tree.move_to_last }
      in "l" | :right then browse_tree { @tree.expand }
      in "h" | :left then browse_tree { @tree.collapse }
      in :enter then jump_to(@tree.cursor) if @tree.cursor
      in :tab then @mode = :page
      else handle_page_key(key)
      end
    end

    def browse_tree
      before = @tree.cursor
      yield
      jump_to(@tree.cursor) unless @tree.cursor == before
    end

    def handle_typing_key(key)
      case key
      in :enter then confirm_search
      in :tab then confirm_search_in_tree
      in :escape then cancel_search
      in :ctrl_n then next_match(1)
      in :ctrl_p then next_match(-1)
      in :backspace
        @search.query.empty? ? cancel_search : update_search(@search.query[...-1])
      in String then update_search(@search.query + key)
      else nil
      end
    end

    def handle_menu_key(key)
      case key
      in "j" | :down then @dropdown.move(1)
      in "k" | :up then @dropdown.move(-1)
      in "l" | :right then descend_menu
      in "h" | :left then ascend_menu
      in :enter then choose(@dropdown.selected)
      in :escape | "q" | "m" | "o" then close_menu
      else nil
      end
    end

    def handle_mouse(mouse)
      return handle_menu_mouse(mouse) if @mode == :menu
      return handle_help_mouse(mouse) if @mode == :help

      confirm_search if @mode == :typing
      stop_hints if @mode == :hint
      over_tree = tree_visible? && mouse.col < tree_width

      case mouse.action
      in :wheel_up then over_tree ? @tree.scroll(-WHEEL_STEP) : scroll(-WHEEL_STEP)
      in :wheel_down then over_tree ? @tree.scroll(WHEEL_STEP) : scroll(WHEEL_STEP)
      in :click then click(mouse, over_tree)
      in :back then go_back
      in :forward then go_forward
      end
    end

    def click(mouse, over_tree)
      if mouse.row.zero?
        segment = breadcrumb.segment_at(mouse.col)
        open_menu(segment) if segment
      elsif over_tree && mouse.row <= body_height
        node = @tree.click(mouse.row - 1, mouse.col)
        choose_in_tree(node) if node
      elsif (reference = reference_under(mouse))
        follow(reference)
      end
    end

    def choose_in_tree(node)
      @tree.cursor = node
      jump_to(node)
    end

    def handle_menu_mouse(mouse)
      case mouse.action
      in :wheel_up then @dropdown.move(-1)
      in :wheel_down then @dropdown.move(1)
      in :click
        node = @dropdown.node_at(mouse.row, mouse.col)
        return choose(node) if node

        close_menu
        click(mouse, false) if mouse.row.zero?
      else nil
      end
    end

    def scroll(delta)
      @pinned_line = nil
      @viewport.scroll_by(delta)
    end

    def jump_to(node)
      @viewport.scroll_to(node.start_line)
      @pinned_line = node.start_line
    end

    def jump_heading(direction)
      line = current_node.start_line
      starts = @document.nodes.map(&:start_line)
      target = direction.positive? ? starts.find { |start| start > line } : starts.reverse.find { |start| start < line }
      jump_to(@document.node_at(target)) if target
    end

    def toggle_tree
      @show_tree = !@show_tree
      @mode = :page
      relayout
    end

    def start_in_outline
      @tree.current = current_node
      focus_tree
    end

    def focus_tree
      return unless tree_visible?

      @mode = :tree
      @tree.focus
    end

    def start_search
      @origin = snapshot
      @mode = :typing
      @search = Search.new(@document, "")
    end

    def update_search(query)
      @search = Search.new(@document, query, origin: @origin.top.resolve(@document))
      @search.found? ? show_match : restore_origin
    end

    def confirm_search
      @mode = :page
      @search = nil if @search.query.empty?
    end

    def confirm_search_in_tree
      confirm_search
      focus_tree
    end

    def cancel_search
      restore_origin
      clear_search
    end

    def clear_search
      @search = @selected = nil
      @mode = :page
    end

    def restore_origin
      @selected = nil
      restore_scroll(@origin)
    end

    def next_match(step)
      show_match if @search&.advance(step)
    end

    def show_match
      match = @search.current
      @viewport.reveal(match.line, heading: @document.node_at(match.line).start_line)
      @selected = @document.reference_at(match.line, match.columns)
      @pinned_line = match.line
    end

    def deepest_segment
      segments = breadcrumb.segments
      segments.reverse.find(&:selected) || segments.first
    end

    def open_menu(segment)
      return if segment.choices.empty?

      @dropdown = UI::Dropdown.new(segment, screen_height: @rows, screen_width: @cols)
      @mode = :menu
    end

    def close_menu
      @dropdown = nil
      @mode = :page
    end

    def choose(node)
      close_menu
      jump_to(node)
    end

    def descend_menu
      node = @dropdown.selected
      return if node.leaf?

      jump_to(node)
      open_menu(breadcrumb.segments.last)
    end

    def ascend_menu
      parent = @dropdown.selected.parent
      return if parent.root?

      jump_to(parent)
      open_menu(breadcrumb.segments[parent.depth])
    end
  end
end
