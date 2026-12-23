# The native binary's entry. It serves on one thread: road/threads is here because Road doesn't compile
# with both road/jwt and road/sqlite without it (fixed since, in rubyspins/spinel#36).
require_relative "app"
require "road/server"
require "road/threads"

Road::Server.from_env(Feed.handler).run
