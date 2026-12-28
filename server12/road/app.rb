# frozen_string_literal: true

require "road"
require "road/jwt"
require "spinoff"
require "spinoff/sql"

# The $12 server challenge's feed API (challenge/SPEC.md). Every request reads SQLite.
class Feed < Road
  STARTED = Time.now.to_i
  SECRET = ENV.fetch("JWT_SECRET")

  LIKES = SQL.from(:likes).where(post_id: SQL.qualify(:posts, :id)).select(SQL.function(:count))
  POSTS = SQL.from(:posts).join(:users, id: :user_id)
    .select({ posts: %i[id body created_at], users: { username: :author } }, LIKES.as(:like_count))

  # The database writes the JSON, so Ruby builds no object for a row.
  FEED = POSTS.order(SQL.desc(SQL.qualify(:posts, :created_at)), SQL.desc(SQL.qualify(:posts, :id))).limit(20).json_query("posts")
  POST = POSTS.where(posts: { id: SQL::ARG }).json_query("post")
  EXISTS = SQL.from(:posts).where(id: SQL::ARG).query

  def self.db
    @db ||= Spinoff.sqlite(ENV.fetch("SQLITE_PATH"), synchronous: "normal", busy_timeout: 5000,
      cache_size: -65_536, mmap_size: 1_073_741_824, temp_store: "memory",
      locking_mode: ENV["FEED_EXCLUSIVE"] ? "exclusive" : "normal") # only this process uses the file
  end

  def self.post_id(text)
    halt 400, { error: "invalid post id" } unless text.match?(/\A[1-9][0-9]*\z/)
    text.to_i
  end

  # [user id, username] of a verified token.
  def self.current_user
    token = bearer_token || halt(401, { error: "missing bearer token" })
    begin
      claims = Road::JWT.decode(token, SECRET)
    rescue Road::JWT::Error
      halt 401, { error: "invalid or expired token" }
    end
    id = claims["sub"].to_s
    name = claims["username"]
    halt 401, { error: "invalid token payload" } unless id.match?(/\A[1-9][0-9]*\z/) && name.is_a?(String)
    [id.to_i, name]
  end

  def self.new_body
    data = json_body { halt 400, { error: "malformed JSON body" } }
    text = data.is_a?(Hash) ? data["body"] : nil
    text = text.is_a?(String) ? text.strip : ""
    halt 400, { error: "body is required" } if text.empty?
    halt 400, { error: "body must be at most 500 characters" } if text.length > 500
    text
  end

  get "/health" do
    db.single_value("SELECT 1", [])
    { status: "ok", db: "ok", uptime_s: Time.now.to_i - STARTED }
  end

  get "/feed" do
    json FEED.all(db)
  end

  get "/posts/:id" do |id|
    json(POST.first(db, post_id(id)) || halt(404, { error: "post not found" }))
  end

  post "/posts" do
    user_id, author = current_user
    text = new_body
    created = db[:posts].returning(:id, :created_at).insert(user_id:, body: text).first
    status 201
    { post: { id: created["id"], body: text, created_at: created["created_at"], author:, like_count: 0 } }
  end

  post "/posts/:id/like" do |id|
    user_id, = current_user
    post = post_id(id)
    halt 404, { error: "post not found" } unless EXISTS.any?(db, post)
    liked = !db[:likes].insert_conflict.insert(user_id:, post_id: post).nil?
    status 201 if liked
    { liked: true, already_liked: !liked, post_id: post }
  end

  not_found { { error: "not found" } }
  error { { error: "internal server error" } }
end
