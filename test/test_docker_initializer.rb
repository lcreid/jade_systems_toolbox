# frozen_string_literal: true

require "test_helper"

module JadeSystemsToolbox
  class TestDockerInitializer < Minitest::Test
    def test_compose_file_path
      initializer = DockerInitializer.new(database: "sqlite")
      assert_equal Pathname("compose-files/rails-app-sqlite/compose.yml"), initializer.compose_file_path
    end

    def test_compose_file_path_no_database
      initializer = DockerInitializer.new(database: "none")
      assert_equal Pathname("compose-files/rails-app/compose.yml"), initializer.compose_file_path
    end

    def test_compose_file_path_no_database_with_playwright
      initializer = DockerInitializer.new(database: "none", end_to_end_tool: "playwright")
      assert_equal Pathname("compose-files/rails-app/playwright/compose.yml"), initializer.compose_file_path
    end

    def test_compose_file_path_no_rails
      initializer = DockerInitializer.new(rails: false)
      assert_equal Pathname("compose-files/ruby-app/compose.yml"), initializer.compose_file_path
    end

    def test_non_rails_app_misconfiguration
      assert_raises StandardError do
        DockerInitializer.new(rails: false, database: "sqlite")
        DockerInitializer.new(rails: false, end_to_end_tool: "playwright")
      end
    end

    Pathname.glob("compose-files/*").reject do
      [
        Pathname("compose-files/Linux"),
        Pathname("compose-files/databases"),
        Pathname("compose-files/end-to-end-tools"),
      ].include?(_1)
    end.each do |dir|
      define_method "test_ruby_version_in_file_#{dir.basename}" do
        initializer = DockerInitializer.new(database: "none", ruby_version: "3.3")
        expected_regexp = /^    image: lenchoreyes\/jade:rails-app-3\.3-\$\{DISTRO_VERSION:-trixie\}$/
        assert_match expected_regexp, initializer.customize_compose_file!(test_compose_file(initializer))
      end

      define_method "test_distro_version_in_file_#{dir.basename}" do
        initializer = DockerInitializer.new(database: "none", distro_version: "bookworm")
        expected_regexp = /^    image: lenchoreyes\/jade:rails-app-\$\{RUBY_VERSION:-4.1\}-bookworm$/
        assert_match expected_regexp, initializer.customize_compose_file!(test_compose_file(initializer))
      end

      [ "mariadb", "mysql", "postgres", "sqlite" ].each do |database|
        define_method "test_database_#{dir.basename}_#{database}" do
          initializer = DockerInitializer.new(database:)
          expected_regexp = /^    image: lenchoreyes\/jade:rails-app-.*-#{database}-/
          assert_match expected_regexp, initializer.customize_compose_file!(test_compose_file(initializer))
        end

        [ "playwright", "selenium" ].each do |end_to_end_tool|
          define_method "test_end_to_end_tool_#{dir.basename}_#{database}_#{end_to_end_tool}" do
            initializer = DockerInitializer.new(database:, end_to_end_tool:)
            expected_regexp = /^    image: .*#{end_to_end_tool}/
            assert_match expected_regexp, initializer.customize_compose_file!(test_compose_file(initializer))
          end
        end
      end
    end

    def test_compose_file_Ruby_version_newer_than_tool_code
      initializer = DockerInitializer.new(database: "none", ruby_version: "3.3")
      expected_regexp = /^    image: lenchoreyes\/jade:rails-app-3\.3-\$\{DISTRO_VERSION:-trixie\}$/
      real_compose_file = test_compose_file(initializer)
      parts = real_compose_file.match(/(.*\$\{RUBY_VERSION:-)(\d+\.\d+)(\}.*)/m)
      test_file = parts[1] + parts[2].next + parts[3]
      assert_match expected_regexp, initializer.customize_compose_file!(test_file)
    end

    def test_dont_require_confirmation_when_force
      initializer = DockerInitializer.new(force: true)

      FileUtils.touch("compose.override.yml")
      assert_silent do
        $stdin.stub :gets, "\n" do
          initializer.write_compose_file("compose.override.yml", "bogon")
        end
      end
      assert_equal "bogon", File.read("compose.override.yml")

      FileUtils.touch("compose.yml")
      assert_silent do
        $stdin.stub :gets, "\n" do
          initializer.write_compose_file("compose.yml", "bogon")
        end
      end
      assert_equal "bogon", File.read("compose.yml")
    end

    private

    def test_compose_file(initializer)
      initializer.compose_file_path.read
    end

    def mock_stdin(&blk)
      original_stdin = $stdin
      $stdin = StringIO.new("\n")
      yield
    ensure
      $stdin = original_stdin
    end
  end
end
