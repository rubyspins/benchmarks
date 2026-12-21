# One process with one thread, as Road's guide asks. Users pause up to 15 s between requests.
threads 1, 1
workers 0
persistent_timeout 75
bind "tcp://#{ENV.fetch("HOST")}:#{ENV.fetch("PORT")}"
