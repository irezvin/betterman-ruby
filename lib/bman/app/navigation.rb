module BMan
  class App
    module Navigation
      private

      def open_page(arguments)
        width = target_render_width
        document = @library.load(arguments, width)

        @arguments = arguments
        @render_width = width
        @document = document
        @viewport = Viewport.new(total: document.size, height: body_height)
        @tree = UI::TreePane.new(document)
      end

      def snapshot
        Position.new(
          arguments: @arguments,
          title: @document.title,
          top: Anchor.capture(@document, @viewport.top),
          pinned: @pinned_line && Anchor.capture(@document, @pinned_line),
          query: @search&.query,
          match_index: @search&.index,
          reference_index: @selected && @document.references.index(@selected),
          folds: @tree.folds
        )
      end

      def restore(position)
        open_page(position.arguments)
        restore_scroll(position)
        @search = position.query && Search.new(@document, position.query)
        @search&.select(position.match_index)
        @selected = position.reference_index && @document.references[position.reference_index]
        restore_tree(position.folds)
      end

      def restore_scroll(position)
        @viewport.scroll_to(position.top.resolve(@document))
        @pinned_line = position.pinned&.resolve(@document)
      end

      def restore_tree(folds)
        @tree.current = current_node
        @tree.filter = tree_filter
        @tree.restore_folds(folds)
        @tree.focus if @mode == :tree
      end

      def go_back = travel(@history.back(snapshot), otherwise: "nothing to go back to")

      def go_forward = travel(@history.forward(snapshot), otherwise: "nothing to go forward to")

      def travel(position, otherwise:)
        if position
          restore(position)
        else
          @notice = otherwise
        end
      end

      def follow(reference)
        origin = snapshot
        open_page(reference.arguments)
        @mode = :page
        @search = @selected = @pinned_line = nil
        @history.push(origin)
        jump_to_anchor(reference.fragment) if reference.fragment
      rescue Error => error
        @notice = error.message.lines.first.to_s.strip
      end

      def jump_to_anchor(anchor)
        node = @document.node_for_anchor(anchor)
        return @notice = "no heading ##{anchor}" unless node

        jump_to(node)
      end
    end
  end
end
