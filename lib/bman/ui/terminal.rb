module BMan
  module UI
    class Terminal
      ENTER = "\e[?1049h\e[?25l\e[?7l\e[?1000h\e[?1006h"
      LEAVE = "\e[?1006l\e[?1000l\e[?7h\e[?25h\e[?1049l"

      def self.keyboard
        $stdin.tty? ? $stdin : File.open("/dev/tty")
      rescue SystemCallError => error
        raise Error, "no terminal to read keys from: #{error.message}"
      end

      def initialize(input: Terminal.keyboard, output: $stdout)
        @input = input
        @output = output
      end

      def size = @output.winsize

      def draw(screen)
        @output.write(screen.to_s)
        @output.flush
      end

      def session
        resize_reader, resize_writer = IO.pipe
        previous_handler = Signal.trap(:WINCH) { resize_writer.write_nonblock(".", exception: false) }

        @input.raw do
          @output.write(ENTER)
          yield events(resize_reader)
        ensure
          @output.write(LEAVE)
          @output.flush
        end
      ensure
        Signal.trap(:WINCH, previous_handler || "DEFAULT")
        [resize_reader, resize_writer].each { |io| io&.close }
      end

      private

      def events(resize_reader)
        Enumerator.new do |events|
          loop do
            ready, = IO.select([@input, resize_reader])

            if ready.include?(resize_reader)
              resize_reader.read_nonblock(1024)
              events << :resize
            end

            next unless ready.include?(@input)

            chunk = @input.readpartial(1024).force_encoding(Encoding::UTF_8).scrub("")
            Input.parse(chunk).each { |event| events << event }
          end
        end
      end
    end
  end
end
