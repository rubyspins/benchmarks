require "nio"
class Road
  # SelectTransport's sockets with nio4r's selector: epoll on Linux, kqueue on macOS and the BSDs.
  # A wait costs what is ready, where IO.select costs every open connection.
  class NIOTransport < SelectTransport
    def initialize
      super
      @selector = NIO::Selector.new
      @monitors = {}
      @ready = []
      register(@wake_r, -1)
    end

    def listen(server, _wake_one = true)
      super
      register(server, server.fileno)
    end

    def unlisten
      return unless @server
      @monitors.delete(@server.fileno)&.close
      super
    end

    def watch(fd)
      super
      register(@ios[fd], fd)
    end

    def wait(timeout)
      @writable.clear
      ready = @ready
      ready.clear
      @selector.select(timeout) do |monitor|
        fd = monitor.value
        if fd == -1
          @wake_r.read_nonblock(64, exception: false)
          next
        end
        ready << fd if monitor.readable?
        @writable << fd if monitor.writable?
      end
      ready
    end

    def accept
      fd = super
      register(@ios[fd], fd) if fd >= 0
      fd
    end

    def watch_write(fd)
      @monitors[fd]&.add_interest(:w)
    end

    def unwatch_write(fd)
      @monitors[fd]&.remove_interest(:w)
    end

    def unwatch_read(fd)
      @monitors[fd]&.remove_interest(:r)
    end

    def close(fd)
      @monitors.delete(fd)&.close
      super
    end

    private

    def register(io, fd)
      monitor = @selector.register(io, :r)
      monitor.value = fd
      @monitors[fd] = monitor
    end
  end
end
