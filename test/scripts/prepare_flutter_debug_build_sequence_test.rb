#!/usr/bin/env ruby
# Debug sequence allocation must stay separate from the packaging sequence.
require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"

class PrepareFlutterDebugBuildSequenceTest < Minitest::Test
  def test_debug_sequence_does_not_change_packaging_counter
    Dir.mktmpdir("msx-debug-sequence-test") do |root|
      scripts = File.join(root, "scripts")
      FileUtils.mkdir_p(scripts)
      FileUtils.cp(File.expand_path("../../scripts/next_local_build_sequence.rb", __dir__), scripts)
      FileUtils.cp(File.expand_path("../../scripts/prepare_flutter_debug_build_sequence.rb", __dir__), scripts)
      packaging_counter = File.join(root, ".msx_local_build_sequence")
      File.write(packaging_counter, "12000\n")

      2.times do
        _output, status = Open3.capture2("ruby", File.join(scripts, "prepare_flutter_debug_build_sequence.rb"), "ios")
        assert status.success?
      end

      assert_equal "12000\n", File.read(packaging_counter)
      assert_equal "10002\n", File.read(File.join(root, ".dart_tool/msx_debug_build_sequence"))
      payload = JSON.parse(File.read(File.join(root, ".dart_tool/msx_local_build_sequence.json")))
      assert_equal "10002", payload.fetch("MSX_LOCAL_BUILD_SEQUENCE")
    end
  end
end
