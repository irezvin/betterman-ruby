module BMan
  class App
    WHEEL_STEP = 3
    MIN_PAGE_WIDTH = 40
    MAX_PAGE_WIDTH = 120
    MIN_WIDTH_FOR_TREE = 70

    def initialize(source, terminal: UI::Terminal.new)
      @source = source
      @terminal = terminal
      @show_tree = true
      @mode = :page
      @search = nil
      @dropdown = nil
      @pinned_line = nil
      @running = true
      measure
      load_document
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

    def load_document
      @render_width = target_render_width
      @document = @source.load(@render_width)
      @viewport = Viewport.new(total: @document.size, height: body_height)
      @tree = UI::TreePane.new(@document)
    end

    def target_render_width = page_width.clamp(MIN_PAGE_WIDTH, MAX_PAGE_WIDTH)

    def relayout
      if target_render_width == @render_width
        @viewport.resize(total: @document.size, height: body_height)
      else
        reload_keeping_position
      end
    end

    def reload_keeping_position
      node = current_node
      titles = node.lineage.drop(1).map(&:title)
      offset = @viewport.top - node.start_line
      load_document
      target = @document.node_for_path(titles)
      @viewport.scroll_to(target.start_line + offset)
      @pinned_line = target.start_line
      repeat_search if @search
    end

    def current_node
      line = @pinned_line || @document.first_content_line(@viewport.top)
      @document.node_at(line)
    end

    def breadcrumb = UI::Breadcrumb.new(current_node, @cols)

    def render
      @tree.current = current_node
      @tree.filter = @search&.found? ? @search.visible_nodes : nil

      screen = UI::Screen.new
      breadcrumb.draw(screen, 0, active: @dropdown&.segment)
      draw_tree(screen) if tree_visible?
      draw_page(screen)
      UI::StatusBar.new(mode: @mode, search: @search, progress: @viewport.progress).draw(screen, @rows - 1, @cols)
      @dropdown&.draw(screen)
      @terminal.draw(screen)
    end

    def draw_tree(screen)
      area = UI::Screen::Area.new(row: 1, col: 0, width: tree_width, height: body_height)
      @tree.draw(screen, area, focused: @mode == :tree)
      body_height.times { |line| screen.put(1 + line, tree_width, UI::Ansi.paint("│", :dim)) }
    end

    def draw_page(screen)
      body_height.times { |line| screen.put(1 + line, page_col - 1, " ") }
      area = UI::Screen::Area.new(row: 1, col: page_col, width: page_width, height: body_height)
      UI::PagePane.new(document: @document, viewport: @viewport, search: @search).draw(screen, area)
    end

    def handle(event)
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
      @mode = :page if @mode == :tree && !tree_visible?
      relayout
    end

    def handle_page_key(key)
      case key
      in "q" then @running = false
      in "j" | :down | :enter then scroll(1)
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
      else nil
      end
    end

    def handle_tree_key(key)
      case key
      in "j" | :down then @tree.move(1)
      in "k" | :up then @tree.move(-1)
      in :page_down then @tree.move_page(1)
      in :page_up then @tree.move_page(-1)
      in "l" | :right then @tree.expand
      in "h" | :left then @tree.collapse
      in :enter then jump_to(@tree.cursor) if @tree.cursor
      in :tab then @mode = :page
      else handle_page_key(key)
      end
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

      @mode = :page if @mode == :typing
      over_tree = tree_visible? && mouse.col < tree_width

      case mouse.action
      in :wheel_up then over_tree ? @tree.scroll(-WHEEL_STEP) : scroll(-WHEEL_STEP)
      in :wheel_down then over_tree ? @tree.scroll(WHEEL_STEP) : scroll(WHEEL_STEP)
      in :click then click(mouse, over_tree)
      end
    end

    def click(mouse, over_tree)
      if mouse.row.zero?
        segment = breadcrumb.segment_at(mouse.col)
        open_menu(segment) if segment
      elsif over_tree && mouse.row <= body_height
        node = @tree.click(mouse.row - 1, mouse.col)
        jump_to(node) if node
      end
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

    def focus_tree
      return unless tree_visible?

      @mode = :tree
      @tree.focus
    end

    def start_search
      @origin = { top: @viewport.top, pinned: @pinned_line }
      @mode = :typing
      @search = Search.new(@document, "")
    end

    def update_search(query)
      @search = Search.new(@document, query, origin: @origin[:top])
      @search.found? ? show_match : restore_origin
    end

    def repeat_search
      @search = Search.new(@document, @search.query, origin: @viewport.top)
      show_match if @search.found?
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
      @search = nil
      @mode = :page
    end

    def restore_origin
      @viewport.scroll_to(@origin[:top])
      @pinned_line = @origin[:pinned]
    end

    def next_match(step)
      show_match if @search&.advance(step)
    end

    def show_match
      line = @search.current.line
      @viewport.reveal(line, heading: @document.node_at(line).start_line)
      @pinned_line = line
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
