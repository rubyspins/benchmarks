# Road's own server on CRuby, with a prototype of a transport that scales with open connections.
require_relative "app"
require "road/server"
require_relative "nio_transport"

Road.send(:remove_const, :SelectTransport)
Road::SelectTransport = Road::NIOTransport
Road::Server.from_env(Feed.handler).run
