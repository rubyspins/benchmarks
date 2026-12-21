FROM once-campfire-road-cruby:app
COPY writer_lock.rb /app/writer_lock.rb
COPY patch.rb /tmp/patch.rb
RUN ruby /tmp/patch.rb
