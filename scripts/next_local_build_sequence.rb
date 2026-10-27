#!/usr/bin/env ruby
# Allocate a monotonically increasing display sequence for builds on this machine.
require "fileutils"

counter_path = ENV["MSX_BUILD_SEQUENCE_FILE"]
counter_path = File.expand_path("../.msx_local_build_sequence", __dir__) if counter_path.to_s.empty?

FileUtils.mkdir_p(File.dirname(counter_path))
File.open(counter_path, File::RDWR | File::CREAT, 0o600) do |counter|
  # Serialize simultaneous iOS/Android builds so they cannot receive the same sequence.
  counter.flock(File::LOCK_EX)
  stored_value = counter.read.strip
  unless stored_value.empty? || stored_value.match?(/\A\d+\z/)
    abort("local build sequence file must contain an integer")
  end
  current = stored_value.empty? ? 10_000 : stored_value.to_i
  abort("local build sequence must be at least 10000") if current < 10_000

  next_sequence = current + 1
  counter.rewind
  counter.truncate(0)
  counter.write("#{next_sequence}\n")
  counter.flush
  counter.fsync
  puts next_sequence
end
