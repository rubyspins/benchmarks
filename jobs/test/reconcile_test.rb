#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative "../lib/reconcile"

def assert(cond, msg)
  raise "FAIL: #{msg}" unless cond
end

# 1. Exact clean reconciliation
clean = JobsBench::Reconciler.reconcile(
  accepted_ids: %w[j1 j2 j3 j4],
  completion_ids: %w[j1 j2 j3],
  failed_ids: %w[j4],
  outstanding_ids: []
)
assert(clean.ok, "expected clean set to pass")
assert(clean.accepted == 4, "accepted count")
assert(clean.unique_completed == 3, "unique completed count")
assert(clean.duplicate_executions == 0, "no duplicates")
assert(clean.missing.empty?, "no missing ids")
assert(clean.unexpected.empty?, "no unexpected ids")

# 2. Detect missing ID
missing = JobsBench::Reconciler.reconcile(
  accepted_ids: %w[j1 j2 j3 j4],
  completion_ids: %w[j1 j3],
  failed_ids: %w[j4],
  outstanding_ids: []
)
assert(!missing.ok, "expected missing ID to fail reconciliation")
assert(missing.missing == ["j2"], "expected j2 missing, got #{missing.missing.inspect}")

# 3. Detect repeated/duplicate ID (even when handler suppresses second effect)
dup = JobsBench::Reconciler.reconcile(
  accepted_ids: %w[j1 j2 j3],
  completion_ids: %w[j1 j2 j2 j3],
  effect_ids: %w[j1 j2 j3]
)
assert(dup.ok, "duplicates still account for all accepted IDs")
assert(dup.unique_completed == 3, "unique completed stays 3")
assert(dup.total_completions == 4, "total completions is 4")
assert(dup.duplicate_executions == 1, "expected 1 duplicate execution")
assert(dup.duplicate_ids == ["j2"], "expected duplicate id j2")
assert(dup.suppressed_duplicates == 1, "expected 1 suppressed duplicate")

# 4. Detect unexpected ID
unexpected = JobsBench::Reconciler.reconcile(
  accepted_ids: %w[j1 j2],
  completion_ids: %w[j1 j2 j99]
)
assert(!unexpected.ok, "expected unexpected ID to fail reconciliation")
assert(unexpected.unexpected == ["j99"], "expected j99 unexpected")

puts "reconcile_test: all 4 checks passed (clean, missing ID, duplicate ID, unexpected ID)"
