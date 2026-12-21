# The native binary's entry.
require_relative "app"
require "road/server"

Road::Server.from_env(Feed.handler).run
