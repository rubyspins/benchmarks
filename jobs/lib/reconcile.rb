# frozen_string_literal: true

require "json"

module JobsBench
  # Independent job reconciliation outside every queue implementation.
  # Compares accepted IDs against recorded completions, terminal failures,
  # and remaining outstanding IDs to detect missing jobs, duplicates, and
  # unexpected executions.
  class Reconciler
    Result = Struct.new(
      :ok,
      :accepted,
      :unique_completed,
      :total_completions,
      :duplicate_executions,
      :duplicate_ids,
      :failed,
      :outstanding,
      :missing,
      :unexpected,
      :suppressed_duplicates,
      keyword_init: true
    ) do
      def to_h
        {
          "ok" => ok,
          "accepted" => accepted,
          "unique_completed" => unique_completed,
          "total_completions" => total_completions,
          "duplicate_executions" => duplicate_executions,
          "duplicate_ids_sample" => duplicate_ids.first(20),
          "failed" => failed,
          "outstanding" => outstanding,
          "missing" => missing.size,
          "missing_ids_sample" => missing.first(20),
          "unexpected" => unexpected.size,
          "unexpected_ids_sample" => unexpected.first(20),
          "suppressed_duplicates" => suppressed_duplicates
        }
      end
    end

    def self.reconcile(accepted_ids:, completion_ids:, failed_ids: [], outstanding_ids: [], effect_ids: nil)
      accepted_set = {}
      accepted_ids.each { |id| accepted_set[id.to_s] = true }

      completion_counts = Hash.new(0)
      completion_ids.each { |id| completion_counts[id.to_s] += 1 }

      failed_set = {}
      failed_ids.each { |id| failed_set[id.to_s] = true }

      outstanding_set = {}
      outstanding_ids.each { |id| outstanding_set[id.to_s] = true }

      duplicate_ids = []
      duplicate_executions = 0
      completion_counts.each do |id, count|
        next if count <= 1

        duplicate_ids << id
        duplicate_executions += (count - 1)
      end

      unexpected = []
      completion_counts.each_key { |id| unexpected << id unless accepted_set.key?(id) }
      failed_set.each_key { |id| unexpected << id unless accepted_set.key?(id) }
      outstanding_set.each_key { |id| unexpected << id unless accepted_set.key?(id) }
      unexpected.uniq!

      missing = []
      accepted_set.each_key do |id|
        accounted = completion_counts.key?(id) || failed_set.key?(id) || outstanding_set.key?(id)
        missing << id unless accounted
      end

      suppressed_duplicates = 0
      if effect_ids
        effect_counts = Hash.new(0)
        effect_ids.each { |id| effect_counts[id.to_s] += 1 }
        completion_counts.each do |id, count|
          if count > 1 && effect_counts[id] == 1
            suppressed_duplicates += (count - 1)
          end
        end
      end

      ok = missing.empty? && unexpected.empty?

      Result.new(
        ok: ok,
        accepted: accepted_set.size,
        unique_completed: completion_counts.size,
        total_completions: completion_ids.size,
        duplicate_executions: duplicate_executions,
        duplicate_ids: duplicate_ids.sort,
        failed: failed_set.size,
        outstanding: outstanding_set.size,
        missing: missing.sort,
        unexpected: unexpected.sort,
        suppressed_duplicates: suppressed_duplicates
      )
    end

    def self.read_id_log(path)
      return [] unless path && File.exist?(path)

      ids = []
      File.foreach(path) do |line|
        s = line.strip
        next if s.empty?

        if s.start_with?("{")
          ids << JSON.parse(s).fetch("id").to_s
        else
          ids << s.split("\t", 2).first
        end
      end
      ids
    end

    def self.reconcile_files(accepted_path:, completions_path:, failed_path: nil, outstanding_path: nil, effects_path: nil)
      reconcile(
        accepted_ids: read_id_log(accepted_path),
        completion_ids: read_id_log(completions_path),
        failed_ids: read_id_log(failed_path),
        outstanding_ids: read_id_log(outstanding_path),
        effect_ids: effects_path ? read_id_log(effects_path) : nil
      )
    end
  end
end
