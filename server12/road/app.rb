# frozen_string_literal: true

require "road"
require "road/jwt"
require "road/sqlite"

# The $12 server challenge's feed API (challenge/SPEC.md). Every request reads SQLite.
class Feed < Road
  STARTED = Time.now.to_i
  SECRET = ENV.fetch("JWT_SECRET")
  # A post's JSON. SQLite writes the answers whole, so Ruby builds no object for a row.
  POST = "'{\"id\":' || p.id || ',\"body\":' || json_quote(p.body) || ',\"created_at\":\"' || p.created_at || " \
         "'\",\"author\":' || json_quote(u.username) || ',\"like_count\":' || " \
         "(SELECT count(*) FROM likes WHERE post_id = p.id) || '}'"
  FROM = "FROM posts p JOIN users u ON u.id = p.user_id"

  # One connection for each process, with its statements prepared once.
  class Store
    attr_reader :ping, :feed, :post, :create, :like, :exists

    def initialize
      db = Road::SQLite.new(ENV.fetch("SQLITE_PATH"))
      db.exec("PRAGMA synchronous=NORMAL")
      db.exec("PRAGMA busy_timeout=5000")
      db.exec("PRAGMA mmap_size=1073741824")
      db.exec("PRAGMA cache_size=-65536")
      db.exec("PRAGMA temp_store=MEMORY")
      # Only this process uses the file, so it can keep the lock and the WAL index to itself.
      db.exec("PRAGMA locking_mode=EXCLUSIVE") if ENV["FEED_EXCLUSIVE"]
      @ping = db.prepare("SELECT 1")
      @feed = db.prepare("SELECT '{\"posts\":[' || group_concat(item, ',') || ']}' FROM " \
                         "(SELECT json_object('id', p.id, 'body', p.body, 'created_at', p.created_at, 'author', u.username, " \
                         "'like_count', (SELECT count(*) FROM likes WHERE post_id = p.id)) AS item " \
                         "#{FROM} ORDER BY p.created_at DESC, p.id DESC LIMIT 20)")
      # +?: with a plain ? SQLite plans this join again for every id.
      @post = db.prepare("SELECT '{\"post\":' || #{POST} || '}' #{FROM} WHERE p.id = +?")
      @create = db.prepare("INSERT INTO posts (user_id, body) VALUES (?, ?) RETURNING json_object('post', json_object(" \
                           "'id', id, 'body', body, 'created_at', created_at, 'author', ?, 'like_count', 0))")
      @like = db.prepare("INSERT INTO likes (user_id, post_id) VALUES (?, ?) ON CONFLICT DO NOTHING RETURNING post_id")
      @exists = db.prepare("SELECT 1 FROM posts WHERE id = ?")
      @db = db
    end
  end

  def self.store = @store ||= Store.new

  # The first column of the only row, or nil. Runs to the end, so a write has committed.
  def self.value(statement)
    found = statement.step ? statement.text(0) : nil
    statement.step if found
    statement.reset
    found
  end

  def self.post_id(text)
    halt 400, {error: "invalid post id"} unless text.match?(/\A[1-9][0-9]*\z/)
    text.to_i
  end

  # [user id, username] of a verified token.
  def self.claims
    authorization = header("authorization").to_s
    halt 401, {error: "missing bearer token"} unless authorization.start_with?("Bearer ")
    begin
      token = Road::JWT.decode(authorization.byteslice(7, authorization.bytesize), SECRET)
    rescue Road::JWT::Error
      halt 401, {error: "invalid or expired token"}
    end
    id = token["sub"].to_s
    name = token["username"]
    halt 401, {error: "invalid token payload"} unless id.match?(/\A[1-9][0-9]*\z/) && name.is_a?(String)
    [id, name.to_s]
  end

  def self.new_body
    begin
      data = JSON.parse(body.dup.force_encoding(Encoding::UTF_8))
    rescue JSON::ParserError
      halt 400, {error: "malformed JSON body"}
    end
    text = data.is_a?(Hash) ? data["body"] : nil
    text = text.is_a?(String) ? text.strip : ""
    halt 400, {error: "body is required"} if text.empty?
    halt 400, {error: "body must be at most 500 characters"} if text.length > 500
    text
  end

  get "/health" do
    value(store.ping)
    json({"status" => "ok", "db" => "ok", "uptime_s" => Time.now.to_i - STARTED})
  end

  get "/feed" do
    json value(store.feed).to_s
  end

  get "/posts/:id" do |id|
    statement = store.post
    statement.bind_int(1, post_id(id))
    post = value(statement)
    halt 404, {error: "post not found"} if post.nil?
    json post.to_s
  end

  post "/posts" do
    user = claims
    text = new_body
    statement = store.create
    statement.bind_int(1, user[0].to_i)
    statement.bind_text(2, text)
    statement.bind_text(3, user[1])
    created = value(statement)
    status 201
    json created.to_s
  end

  post "/posts/:id/like" do |id|
    user = claims
    post = post_id(id)
    exists = store.exists
    exists.bind_int(1, post)
    halt 404, {error: "post not found"} if value(exists).nil?
    like = store.like
    like.bind_int(1, user[0].to_i)
    like.bind_int(2, post)
    liked = !value(like).nil?
    status 201 if liked
    json({"liked" => true, "already_liked" => !liked, "post_id" => post})
  end

  not_found { {error: "not found"} }
  error { {error: "internal server error"} }
end
